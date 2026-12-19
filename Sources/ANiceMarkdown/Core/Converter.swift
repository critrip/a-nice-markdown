import Foundation

/// App state: file queue, save options, conversion.
@MainActor
final class Converter: ObservableObject {
    static let shared = Converter()

    @Published var jobs: [Job] = []
    @Published var cliVersion: String? = nil
    @Published var cliMissing = false
    /// Interface language: `Localizer.systemChoice` or a language code (see Localization.swift)
    @Published var language: String = Localizer.shared.choice {
        didSet { Localizer.shared.select(language) }
    }

    /// Languages the interface can use: English plus every .po catalog found
    var languages: [Language] { Localizer.shared.available }

    /// Scans the language folders again (after adding or editing a .po file)
    func reloadLanguages() {
        Localizer.shared.reload()
        if language != Localizer.systemChoice, !languages.contains(where: { $0.code == language }) {
            language = Localizer.systemChoice
        }
        objectWillChange.send()
        flash(L("Languages reloaded"))
    }

    func openLanguagesFolder() {
        Platform.openFolder(Localizer.userFolder)
    }
    @Published var appearance: Appearance = Appearance.saved {
        didSet {
            defaults.set(appearance.rawValue, forKey: "appearance")
            Platform.apply(appearance)
        }
    }
    /// Queue paused: waiting files only start with Play
    @Published var paused = false
    /// Above this many files a batch doesn't start by itself: Play is needed
    nonisolated static let autoStartLimit = 10
    @Published var isReady = false
    /// OCR for scanned PDFs. Only off/local is remembered: Firecrawl never turns on by itself
    /// (privacy), it has to be chosen again at every launch.
    @Published var ocrMode: OCRMode = OCRMode.saved {
        didSet { if ocrMode != .firecrawl { defaults.set(ocrMode.rawValue, forKey: "ocrMode") } }
    }
    @Published var parseMode: ParseMode = ParseMode(rawValue: UserDefaults.standard.string(forKey: "parseMode") ?? "") ?? .auto {
        didSet { defaults.set(parseMode.rawValue, forKey: "parseMode") }
    }
    /// Firecrawl self-hosted (vuoto = https://api.firecrawl.dev)
    @Published var apiURL: String = UserDefaults.standard.string(forKey: "apiURL") ?? "" {
        didSet { defaults.set(apiURL, forKey: "apiURL") }
    }
    /// Firecrawl API key, stored in the macOS Keychain (empty = keyless)
    @Published var apiKey: String = Platform.keychainRead("firecrawl-api-key") ?? "" {
        didSet { Platform.keychainWrite("firecrawl-api-key", apiKey) }
    }
    @Published var pending: PendingBatch? = nil
    /// Short notice at the bottom of the window (e.g. "Nothing to convert in the clipboard")
    @Published var notice: String? = nil
    /// Shows the "Convert from a link" field
    @Published var urlEntry = false

    @Published var saveNextToOriginal: Bool {
        didSet { defaults.set(saveNextToOriginal, forKey: "saveNextToOriginal") }
    }
    @Published var keepStructure: Bool {
        didSet { defaults.set(keepStructure, forKey: "keepStructure") }
    }
    /// What to do when a .md with the same name already exists
    @Published var existingFiles: ExistingFiles = ExistingFiles.saved {
        didSet { defaults.set(existingFiles.rawValue, forKey: "existingFiles") }
    }
    /// Batch waiting for "Replace" or "Keep Both" (shown as an alert)
    @Published var existingPrompt: ExistingFilesPrompt? = nil
    @Published var outDir: URL {
        didSet { defaults.set(outDir.path, forKey: "outDir") }
    }

    private let defaults = UserDefaults.standard
    private var cli: AnydocCLI.Location?
    private var running = 0
    /// Destinations already taken by running conversions: stops two files with the
    /// same name, converted in parallel, from ending up in the same .md
    private var reserved: Set<String> = []
    private let maxConcurrent = 3

    init() {
        let d = UserDefaults.standard
        saveNextToOriginal = d.bool(forKey: "saveNextToOriginal")
        keepStructure = d.object(forKey: "keepStructure") as? Bool ?? true
        if let p = d.string(forKey: "outDir") {
            outDir = URL(fileURLWithPath: p, isDirectory: true)
        } else {
            outDir = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Downloads/a-nice-markdown", isDirectory: true)
        }
        Task { await setup() }
        let saved = appearance
        DispatchQueue.main.async { Platform.apply(saved) }
    }

    private func setup() async {
        isReady = false
        cliMissing = false
        guard let loc = await AnydocCLI.locate() else {
            cliMissing = true
            return
        }
        cli = loc
        cliMissing = false
        isReady = true
        cliVersion = await AnydocCLI.version(loc)
        pump()
    }

    /// Checks again whether anydoc is installed (after installing it, without restarting the app)
    func recheck() {
        Task { await setup() }
    }

    nonisolated static let githubURL = URL(string: "https://github.com/firecrawl/anydoc")!
    nonisolated static let installCommand = "npm install -g @firecrawl/anydoc"
    nonisolated static let author = "@CriTrip"
    nonisolated static let translateURL = URL(string: "https://github.com/critrip/a-nice-markdown/blob/main/TRANSLATING.md")!

    /// anydoc status for the header
    var status: String {
        if cliMissing { return L("anydoc not found") }
        if !isReady { return L("Looking for anydoc…") }
        return "anydoc " + (cliVersion ?? "")
    }

    // MARK: New items

    /// Files, folders or links dropped or chosen: open the save-options sheet.
    func add(_ urls: [URL]) {
        add(sources: urls.map(Source.from))
    }

    func add(sources: [Source]) {
        guard !sources.isEmpty else { return }
        pending = PendingBatch(items: (pending?.items ?? []) + sources)
        Platform.activate()
    }

    /// Typed links (one or more, separated by spaces or new lines). Returns an error or nil.
    func addLinks(_ text: String) -> String? {
        let parts = text.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        let links = parts.compactMap { s -> URL? in
            guard let u = URL(string: s), ["http", "https"].contains(u.scheme?.lowercased() ?? ""), u.host != nil else { return nil }
            return u
        }
        guard !links.isEmpty, links.count == parts.count else {
            return L("Enter one or more links starting with http:// or https://")
        }
        add(sources: links.map { .remote($0) })
        return nil
    }

    /// Converts what's in the clipboard: files copied in Finder, links, formatted text (RTF)
    func pasteFromClipboard() {
        let items = Platform.clipboardSources()
        if items.isEmpty {
            flash(L("Nothing to convert in the clipboard: copy files, a link or formatted text (e.g. from Word)."))
        } else {
            add(sources: items)
        }
    }

    func flash(_ text: String) {
        notice = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            if self?.notice == text { self?.notice = nil }
        }
    }

    /// Confirmation from the options sheet. Returns an error message or nil.
    func confirm(path: String) -> String? {
        guard let batch = pending else { return nil }
        let mode: SaveMode
        if saveNextToOriginal && batch.onlyFiles {
            mode = .nextToOriginal
        } else {
            let expanded = (path.trimmingCharacters(in: .whitespacesAndNewlines) as NSString).expandingTildeInPath
            guard expanded.hasPrefix("/") else { return L("Enter an absolute path (e.g. ~/Documents/markdown)") }
            let dir = URL(fileURLWithPath: expanded, isDirectory: true)
            do { try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true) }
            catch { return L("Can't create the folder: %@", error.localizedDescription) }
            outDir = dir
            mode = .folder(dir, keepStructure: keepStructure)
        }
        pending = nil
        let jobs = makeJobs(batch.items, mode: mode)
        let conflicting = Self.conflicting(jobs)
        switch existingFiles {
        case .keepBoth:
            enqueue(jobs)
        case .replace:
            conflicting.forEach { $0.overwrite = true }
            enqueue(jobs)
        case .ask:
            if conflicting.isEmpty { enqueue(jobs) }
            else {
                // wait for the options sheet to close, or the alert won't show
                let prompt = ExistingFilesPrompt(jobs: jobs, conflicting: conflicting)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.existingPrompt = prompt }
            }
        }
        return nil
    }

    func cancelPending() { pending = nil }

    /// Answer to the "already exist" alert: replace them, keep both, or (nil) cancel the batch
    func resolveExisting(replace: Bool?) {
        guard let prompt = existingPrompt else { return }
        existingPrompt = nil
        guard let replace else { return }
        if replace { prompt.conflicting.forEach { $0.overwrite = true } }
        enqueue(prompt.jobs)
    }

    /// Jobs whose .md already exists on disk, one per destination: if two files of the batch
    /// share a destination, only the first replaces it and the other gets "name (2).md"
    private static func conflicting(_ jobs: [Job]) -> [Job] {
        var seen: Set<String> = []
        var out: [Job] = []
        for job in jobs where job.state == .waiting {
            let path = job.destination.path
            guard !seen.contains(path) else { continue }
            seen.insert(path)
            if FileManager.default.fileExists(atPath: path) { out.append(job) }
        }
        return out
    }

    private func enqueue(_ new: [Job]) {
        jobs.append(contentsOf: new)
        if new.filter({ $0.state == .waiting }).count > Self.autoStartLimit { paused = true }
        pump()
    }

    private func makeJobs(_ items: [Source], mode: SaveMode) -> [Job] {
        let fm = FileManager.default
        var new: [Job] = []
        for item in items {
            let url: URL
            switch item {
            case .file(let u): url = u
            case .remote(let u):
                new.append(Job(source: item, rel: Self.linkName(u), mode: mode))
                continue
            case .clipboard:
                new.append(Job(source: item, rel: Self.clipboardName(), mode: mode))
                continue
            }
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else { continue }
            if isDir.boolValue {
                let root = url.standardizedFileURL
                let base = root.path.hasSuffix("/") ? root.path : root.path + "/"
                guard let en = fm.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey],
                                             options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { continue }
                for case let f as URL in en {
                    guard (try? f.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else { continue }
                    if f.lastPathComponent.hasPrefix("~$") { continue } // Office lock file
                    let p = f.standardizedFileURL.path
                    let inside = p.hasPrefix(base) ? String(p.dropFirst(base.count)) : f.lastPathComponent
                    new.append(Job(source: .file(f), rel: root.lastPathComponent + "/" + inside, mode: mode))
                }
            } else if !url.lastPathComponent.hasPrefix("~$") {
                new.append(Job(source: .file(url), rel: url.lastPathComponent, mode: mode))
            }
        }
        return new
    }

    /// "https://example.com/docs/report.pdf" → "example.com/report.pdf"
    private static func linkName(_ u: URL) -> String {
        var name = u.lastPathComponent.removingPercentEncoding ?? u.lastPathComponent
        if name.isEmpty || name == "/" { name = u.host ?? "link" }
        name = name.replacingOccurrences(of: ":", with: "-")
        return (u.host ?? "link") + "/" + name
    }

    /// "Clipboard 2026-12-18 10-42-05"
    private static func clipboardName() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH-mm-ss"
        return L("Clipboard") + " " + f.string(from: Date())
    }

    // MARK: Queue commands

    var waitingCount: Int { jobs.filter { $0.state == .waiting }.count }
    var hasActiveWork: Bool { jobs.contains { $0.state == .waiting || $0.state == .running } }

    /// Batch progress: finished files / files to convert (0…1)
    var progress: Double {
        let todo = jobs.filter { $0.state != .skipped }
        guard !todo.isEmpty else { return 0 }
        return Double(todo.filter { $0.state == .done || $0.state == .failed }.count) / Double(todo.count)
    }

    func start() {
        paused = false
        pump()
    }

    /// Pauses the queue: running conversions finish, the others wait
    func pause() { paused = true }

    func togglePlay() { paused ? start() : pause() }

    func remove(_ job: Job) {
        guard job.state != .running else { return }
        jobs.removeAll { $0.id == job.id }
    }

    /// Removes every file that hasn't started yet
    func clearQueue() {
        jobs.removeAll { $0.state == .waiting }
    }

    func clearFinished() {
        jobs.removeAll { $0.state != .waiting && $0.state != .running }
    }

    var summary: String {
        guard !jobs.isEmpty else { return "" }
        func count(_ s: JobState) -> Int { jobs.filter { $0.state == s }.count }
        var s = L("Converted: %d", count(.done))
            + " · " + L("Errors: %d", count(.failed))
            + " · " + L("Queued: %d", count(.waiting) + count(.running))
        if count(.skipped) > 0 { s += " · " + L("Skipped: %d", count(.skipped)) }
        return s
    }

    // MARK: Queue

    private func pump() {
        guard cli != nil, !paused else { return }
        while running < maxConcurrent, let job = jobs.first(where: { $0.state == .waiting }) {
            running += 1
            job.state = .running
            objectWillChange.send()
            Task {
                await convert(job)
                running -= 1
                objectWillChange.send()
                pump()
            }
        }
    }

    private func convert(_ job: Job) async {
        guard let cli else { job.state = .failed; job.message = L("anydoc not found"); return }
        let fm = FileManager.default
        let target = job.overwrite && !reserved.contains(job.destination.path)
            ? job.destination
            : Self.unique(job.destination, excluding: reserved)
        reserved.insert(target.path)
        defer { reserved.remove(target.path) }
        // Replacing: convert into a hidden file next to it, and swap only if the conversion succeeds,
        // so a failed conversion never destroys the existing .md
        let replacing = fm.fileExists(atPath: target.path)
        let dest = replacing
            ? target.deletingLastPathComponent()
                .appendingPathComponent(".\(target.deletingPathExtension().lastPathComponent)-\(UUID().uuidString.prefix(8)).md")
            : target
        do {
            try fm.createDirectory(at: dest.deletingLastPathComponent(), withIntermediateDirectories: true)
        } catch {
            job.state = .failed
            job.message = L("Can't create the folder: %@", error.localizedDescription)
            return
        }
        let input: AnydocCLI.Input
        switch job.source {
        case .file(let u):
            input = .path(u.path)
        case .clipboard(let d, let format):
            input = .data(d, format: format)
        case .remote(let u):
            job.message = L("Downloading…")
            switch await Self.download(u) {
            case .failure(let e):
                job.state = .failed
                job.message = e.text
                return
            case .success(let (data, format)):
                job.message = ""
                input = .data(data, format: format)
            }
        }
        let firecrawl = ocrMode == .firecrawl ? AnydocCLI.OCR(parseMode: parseMode, apiKey: apiKey, apiURL: apiURL) : nil
        var problem: String? = nil
        if let failure = await AnydocCLI.convert(cli, input: input, output: dest, ocr: firecrawl) {
            // scanned PDF: OCR on the Mac with Vision
            if failure.needsOCR, ocrMode == .local {
                problem = await localOCR(job, input: input, output: dest)
            } else {
                problem = failure.message
            }
        }
        if replacing, problem == nil {
            do { _ = try fm.replaceItemAt(target, withItemAt: dest) }
            catch { problem = L("Can't write the file: %@", error.localizedDescription) }
        }
        if let problem {
            if replacing { try? fm.removeItem(at: dest) }
            job.state = .failed
            job.message = problem
            return
        }
        finish(job, target)
    }

    private func finish(_ job: Job, _ dest: URL) {
        job.output = dest
        job.state = .done
        // from the clipboard back to the clipboard: the Markdown is ready to paste
        if case .clipboard = job.source {
            Platform.copyToClipboard(contentsOf: dest)
            flash(L("Markdown copied to the clipboard"))
        }
        job.message = dest.path
    }

    /// Local OCR (Vision) of a scanned PDF: writes the .md to `output`. Returns nil or the error.
    private func localOCR(_ job: Job, input: AnydocCLI.Input, output: URL) async -> String? {
        let url: URL?, data: Data?
        switch input {
        case .path(let p): url = URL(fileURLWithPath: p); data = nil
        case .data(let d, _): url = nil; data = d
        }
        let result = await LocalOCR.markdown(fileAt: url, data: data) { page, total in
            Task { @MainActor in
                job.message = L("OCR on this Mac: page %d of %d…", page, total)
            }
        }
        switch result {
        case .failure(let f):
            return f.message
        case .success(let md):
            do {
                try md.write(to: output, atomically: true, encoding: .utf8)
                return nil
            } catch {
                return L("Can't write the file: %@", error.localizedDescription)
            }
        }
    }

    struct DownloadError: Error { let text: String }

    /// Downloads a link into memory. Web pages are rejected: anydoc converts documents, not websites.
    private static func download(_ url: URL) async -> Result<(Data, String?), DownloadError> {
        var req = URLRequest(url: url, timeoutInterval: 60)
        req.setValue("ANiceMarkdown", forHTTPHeaderField: "User-Agent")
        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            if let http = resp as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                return .failure(.init(text: L("Download failed: HTTP %d", http.statusCode)))
            }
            let mime = (resp.mimeType ?? "").lowercased()
            if mime == "text/html" || mime == "application/xhtml+xml" {
                return .failure(.init(text: L("This link is a web page, not a document: anydoc converts files like PDF, Word or Excel.")))
            }
            // CSV has no signature: anydoc needs to be told
            let isCSV = mime == "text/csv" || url.pathExtension.lowercased() == "csv"
            return .success((data, isCSV ? "csv" : nil))
        } catch {
            return .failure(.init(text: L("Download failed: %@", error.localizedDescription)))
        }
    }

    /// Never overwrites: "name.md" → "name (2).md" …
    static func unique(_ url: URL, excluding taken: Set<String> = []) -> URL {
        let fm = FileManager.default
        func free(_ u: URL) -> Bool { !fm.fileExists(atPath: u.path) && !taken.contains(u.path) }
        guard !free(url) else { return url }
        let dir = url.deletingLastPathComponent()
        let name = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension
        var i = 2
        while true {
            let c = dir.appendingPathComponent("\(name) (\(i)).\(ext)")
            if free(c) { return c }
            i += 1
        }
    }
}
