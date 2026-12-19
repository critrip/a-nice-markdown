import Foundation

/// Extensions anydoc converts to Markdown (checked with formatFromExtension in anydoc 0.2.5).
/// anydoc detects the real format from the content; the extension only decides what to send it.
let supportedExtensions: Set<String> = [
    "doc", "docx", "docm", "odt", "rtf",                       // documents
    "ppt", "pptx", "pptm", "pps", "ppsx", "ppsm", "pot", "odp", // presentations
    "xls", "xlsx", "xlsm", "xlsb", "ods", "csv",                // spreadsheets
    "pdf", "epub",
]

/// How anydoc uses Firecrawl Parse when hosted OCR is on (--parse-mode)
enum ParseMode: String, CaseIterable {
    case auto, fast, ocr
}

/// OCR for scanned PDFs (the ones anydoc rejects with exit code 3).
/// `.firecrawl` is never saved: every launch starts from off or local (privacy).
enum OCRMode: String, CaseIterable {
    /// scanned PDFs fail
    case off
    /// Vision on the Mac: nothing leaves the computer
    case local
    /// `anydoc --ocr hosted`: the whole PDF is sent to Firecrawl
    case firecrawl

    /// Saved choice (off or local only); local if none
    static var saved: OCRMode {
        let m = OCRMode(rawValue: UserDefaults.standard.string(forKey: "ocrMode") ?? "") ?? .local
        return m == .firecrawl ? .local : m
    }
}

enum JobState { case waiting, running, done, failed, skipped }

/// Where the document comes from
enum Source {
    /// file or folder on the Mac
    case file(URL)
    /// http(s) link: downloaded into memory and piped to anydoc through standard input
    case remote(URL)
    /// clipboard content (e.g. text copied from Word = RTF), piped through standard input
    case clipboard(Data, format: String)

    var isFile: Bool { if case .file = self { return true } else { return false } }

    /// "http://…" scritto o trascinato → link; altrimenti file
    static func from(_ url: URL) -> Source {
        ["http", "https"].contains(url.scheme?.lowercased() ?? "") ? .remote(url) : .file(url)
    }
}

/// Where to save the .md files
enum SaveMode {
    case nextToOriginal
    case folder(URL, keepStructure: Bool)
}

/// What to do when a Markdown file with the same name already exists in the destination
enum ExistingFiles: String, CaseIterable {
    /// ask once per batch: replace or keep both
    case ask
    /// never overwrite: "name.md" → "name (2).md"
    case keepBoth
    /// replace the existing file (only after a successful conversion)
    case replace

    static var saved: ExistingFiles {
        ExistingFiles(rawValue: UserDefaults.standard.string(forKey: "existingFiles") ?? "") ?? .ask
    }

    var label: String {
        switch self {
        case .ask: return L("Ask me")
        case .keepBoth: return L("Keep both")
        case .replace: return L("Replace")
        }
    }
}

/// Files of a batch whose .md already exists, waiting for "Replace" or "Keep Both"
struct ExistingFilesPrompt: Identifiable {
    let id = UUID()
    let jobs: [Job]
    /// one job per destination that already exists on disk
    let conflicting: [Job]
}

/// Added items waiting for the user to choose where to save them
struct PendingBatch: Identifiable {
    let id = UUID()
    let items: [Source]

    /// "Next to the original" only makes sense when every item is a file
    var onlyFiles: Bool { items.allSatisfy(\.isFile) }

    var title: String {
        guard items.count == 1, let item = items.first else {
            return L("Items selected: %d", items.count)
        }
        switch item {
        case .file(let u): return u.lastPathComponent
        case .remote(let u): return u.absoluteString
        case .clipboard(_, let f): return L("Clipboard") + " (" + f.uppercased() + ")"
        }
    }
}

/// A single document to convert
final class Job: ObservableObject, Identifiable {
    let id = UUID()
    let source: Source
    /// displayed name and relative path for the folder structure
    /// (e.g. "Clients/Quotes/offer.docx", "example.com/report.pdf", "Clipboard 2026-12-18 10-42-05")
    let rel: String
    let mode: SaveMode
    @Published var state: JobState
    @Published var output: URL? = nil
    @Published var message: String = ""
    /// Replace the existing .md at `destination` instead of creating "name (2).md"
    var overwrite = false

    init(source: Source, rel: String, mode: SaveMode) {
        self.source = source
        self.rel = rel
        self.mode = mode
        if case .file(let u) = source {
            state = supportedExtensions.contains(u.pathExtension.lowercased()) ? .waiting : .skipped
        } else {
            state = .waiting
        }
    }

    /// Path, link or "clipboard": for the hover tooltip
    var origin: String {
        switch source {
        case .file(let u): return u.path
        case .remote(let u): return u.absoluteString
        case .clipboard: return L("Clipboard")
        }
    }

    /// Path of the .md file to create
    var destination: URL {
        switch mode {
        case .nextToOriginal:
            if case .file(let u) = source { return u.deletingPathExtension().appendingPathExtension("md") }
            // doesn't happen: links and clipboard always get a folder (see Converter.confirm)
            return FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Downloads").appendingPathComponent(Self.mdName(rel))
        case .folder(let root, let keepStructure):
            let path = keepStructure ? rel : (rel as NSString).lastPathComponent
            return root.appendingPathComponent(Self.mdName(path))
        }
    }

    /// "a/b/offer.docx" → "a/b/offer.md", "example.com/report" → "example.com/report.md"
    /// (only strips letter-only extensions, so "v1.05" stays whole)
    private static func mdName(_ path: String) -> String {
        let ext = (path as NSString).pathExtension
        let isExt = !ext.isEmpty && ext.count <= 5 && ext.allSatisfy(\.isLetter)
        let base = isExt ? (path as NSString).deletingPathExtension : path
        return base + ".md"
    }
}
