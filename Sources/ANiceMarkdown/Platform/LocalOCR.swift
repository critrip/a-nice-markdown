// Local OCR of scanned PDFs with Apple frameworks: PDFKit renders each page as an image,
// Vision recognises its text. Nothing leaves the Mac.

import AppKit
import PDFKit
import Vision

enum LocalOCR {
    struct Failure: Error { let message: String }

    /// Recognised languages, in order of preference: the interface language, the macOS preferred
    /// languages, then English; only those Vision supports, at most four.
    static let languages: [String] = {
        let supported = (try? VNRecognizeTextRequest().supportedRecognitionLanguages()) ?? ["en-US"]
        let wanted = [Localizer.shared.current.code] + Locale.preferredLanguages + ["en-US"]
        var picked: [String] = []
        for code in wanted {
            let locale = Locale(identifier: code)
            guard let lang = locale.language.languageCode?.identifier else { continue }
            let region = locale.region?.identifier
            // exact match ("pt-BR"), else any variant of the same language ("zh-Hans", "de-DE")
            let hit = supported.first { $0 == lang + "-" + (region ?? "") }
                ?? supported.first { $0.hasPrefix(lang + "-") || $0 == lang }
            if let hit, !picked.contains(hit) { picked.append(hit) }
        }
        return Array(picked.prefix(4))
    }()

    /// Recognises the text of a PDF (file or in-memory data) and returns it as Markdown:
    /// paragraphs separated by blank lines, `---` between pages.
    /// Runs off the main thread; `progress(page, total)` is called for every page.
    static func markdown(fileAt url: URL?, data: Data?,
                         progress: @escaping @Sendable (Int, Int) -> Void) async -> Result<String, Failure> {
        await Task.detached(priority: .userInitiated) {
            let doc: PDFDocument?
            if let url { doc = PDFDocument(url: url) } else if let data { doc = PDFDocument(data: data) } else { doc = nil }
            guard let doc else {
                return .failure(Failure(message: L("Can't open the PDF for OCR.")))
            }
            if doc.isLocked {
                return .failure(Failure(message: L("The PDF is password-protected.")))
            }
            var pages: [String] = []
            for i in 0..<doc.pageCount {
                progress(i + 1, doc.pageCount)
                guard let page = doc.page(at: i), let image = render(page) else { continue }
                do {
                    let text = try recognize(image)
                    if !text.isEmpty { pages.append(text) }
                } catch {
                    return .failure(Failure(message: L("OCR failed: %@", error.localizedDescription)))
                }
            }
            guard !pages.isEmpty else {
                return .failure(Failure(message: L("OCR found no text in this PDF.")))
            }
            return .success(pages.joined(separator: "\n\n---\n\n") + "\n")
        }.value
    }

    /// Page → opaque image on white at about 300 dpi (at most 4000 pixels on the long side), rotation included.
    /// No transparency: with a transparent background Vision drops whole lines.
    private static func render(_ page: PDFPage) -> CGImage? {
        let box = page.bounds(for: .mediaBox)
        var size = box.size
        if page.rotation % 180 != 0 { size = CGSize(width: size.height, height: size.width) }
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = min(300.0 / 72.0, 4000.0 / max(size.width, size.height))
        let w = Int((size.width * scale).rounded()), h = Int((size.height * scale).rounded())
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        ctx.interpolationQuality = .high
        ctx.scaleBy(x: scale, y: scale)
        page.transform(ctx, for: .mediaBox) // box origin and page rotation
        page.draw(with: .mediaBox, to: ctx)
        return ctx.makeImage()
    }

    /// Text recognised in an image, split into paragraphs
    private static func recognize(_ image: CGImage) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = languages
        try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])

        // lines from top to bottom (Vision's origin is bottom-left)
        let lines = (request.results ?? [])
            .compactMap { o -> (text: String, box: CGRect)? in
                guard let s = o.topCandidates(1).first?.string.trimmingCharacters(in: .whitespaces), !s.isEmpty else { return nil }
                return (s, o.boundingBox)
            }
            .sorted { a, b in
                // same line (they overlap vertically): left to right
                if abs(a.box.midY - b.box.midY) < min(a.box.height, b.box.height) / 2 { return a.box.minX < b.box.minX }
                return a.box.midY > b.box.midY
            }

        // step between one line and the next (distance between centres); side-by-side lines don't count
        let pitches = zip(lines, lines.dropFirst())
            .map { $0.box.midY - $1.box.midY }
            .filter { $0 > 0.004 }
            .sorted()
        // normal step inside a paragraph: the lower quartile, so blank lines don't skew it
        let base = pitches.isEmpty ? 0 : pitches[pitches.count / 4]

        var paragraphs: [String] = []
        var current = ""
        var previous: CGRect? = nil
        for line in lines {
            if let prev = previous {
                let pitch = prev.midY - line.box.midY
                // a blank line in between (step much longer than normal) = new paragraph
                let newParagraph = pitches.count >= 2 ? pitch > base * 1.5 : pitch > max(prev.height, line.box.height) * 2
                if newParagraph {
                    paragraphs.append(current)
                    current = line.text
                } else if current.hasSuffix("-"), line.text.first?.isLowercase == true {
                    current = String(current.dropLast()) + line.text // word hyphenated across lines
                } else {
                    current += " " + line.text
                }
            } else {
                current = line.text
            }
            previous = line.box
        }
        if !current.isEmpty { paragraphs.append(current) }
        return paragraphs.joined(separator: "\n\n")
    }
}
