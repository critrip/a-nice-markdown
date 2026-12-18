import Foundation

/// Access to the `anydoc` CLI (npm install -g @firecrawl/anydoc)
enum AnydocCLI {
    struct Location {
        let binary: String
        let environment: [String: String]
    }

    /// Apps launched from Finder don't inherit the shell's PATH,
    /// so ask zsh for it (login + interactive, so nvm and Homebrew setups work too).
    static func locate() async -> Location? {
        var env = ProcessInfo.processInfo.environment
        let (_, out) = await run("/bin/zsh",
            ["-lic", "echo __PATH__$PATH; echo __BIN__$(command -v anydoc)"], env: env)
        var bin: String?
        for line in out.split(separator: "\n") {
            if line.hasPrefix("__PATH__") { env["PATH"] = String(line.dropFirst(8)) }
            if line.hasPrefix("__BIN__"), line.count > 7 { bin = String(line.dropFirst(7)) }
        }
        if bin == nil {
            bin = ["/opt/homebrew/bin/anydoc", "/usr/local/bin/anydoc"]
                .first { FileManager.default.isExecutableFile(atPath: $0) }
        }
        guard let bin, FileManager.default.isExecutableFile(atPath: bin) else { return nil }
        return Location(binary: bin, environment: env)
    }

    static func version(_ loc: Location) async -> String? {
        let (code, out) = await run(loc.binary, ["--version"], env: loc.environment)
        return code == 0 ? out.trimmingCharacters(in: .whitespacesAndNewlines) : nil
    }

    /// What to convert: a file, or data piped through standard input (`anydoc -`).
    /// `format` (--format) is only needed when anydoc can't detect it from the content, e.g. CSV.
    enum Input {
        case path(String)
        case data(Data, format: String?)
    }

    /// Options for OCR on Firecrawl. nil = hosted OCR off (anydoc rejects scanned PDFs).
    struct OCR {
        var parseMode: ParseMode
        var apiKey: String       // empty = keyless
        var apiURL: String       // vuota = https://api.firecrawl.dev
    }

    /// Outcome of a failed conversion
    struct Failure: Error {
        let message: String
        /// anydoc exited with code 3: scanned PDF, OCR needed
        var needsOCR = false
    }

    /// Converts `input` into `output`. Returns nil on success, otherwise the error.
    static func convert(_ loc: Location, input: Input, output: URL, ocr: OCR?) async -> Failure? {
        var args: [String]
        var stdin: Data? = nil
        switch input {
        case .path(let p):
            args = [p]
        case .data(let d, let format):
            args = ["-"]
            if let format { args += ["--format", format] }
            stdin = d
        }
        args += ["-o", output.path]
        var env = loc.environment
        if let ocr {
            args += ["--ocr", "hosted", "--parse-mode", ocr.parseMode.rawValue]
            let url = ocr.apiURL.trimmingCharacters(in: .whitespaces)
            if !url.isEmpty { args += ["--api-url", url] }
            // the key goes through the environment, not the arguments (which are visible with ps)
            let key = ocr.apiKey.trimmingCharacters(in: .whitespaces)
            if !key.isEmpty { env["FIRECRAWL_API_KEY"] = key }
        }
        let (code, out) = await run(loc.binary, args, env: env, stdin: stdin)
        if code == 0, FileManager.default.fileExists(atPath: output.path) { return nil }
        if code == 3 {
            return Failure(message: tr("Scanned PDF (image-only pages): turn on OCR to convert it.",
                                       "PDF scansionato (pagine solo immagine): attiva l'OCR per convertirlo."),
                           needsOCR: true)
        }
        let msg = out.trimmingCharacters(in: .whitespacesAndNewlines)
        return Failure(message: msg.isEmpty ? tr("anydoc exited with code ", "anydoc è uscito con codice ") + "\(code)"
                                            : String(msg.prefix(600)))
    }

    /// Runs a process off the main thread; stdout and stderr merged. `stdin` is written to standard input.
    static func run(_ exe: String, _ args: [String], env: [String: String], stdin: Data? = nil) async -> (Int32, String) {
        await Task.detached {
            // if anydoc exits before reading everything, writing to the closed pipe must not crash the app
            signal(SIGPIPE, SIG_IGN)
            let p = Process()
            p.executableURL = URL(fileURLWithPath: exe)
            p.arguments = args
            p.environment = env
            let pipe = Pipe()
            p.standardOutput = pipe
            p.standardError = pipe
            let inPipe = stdin == nil ? nil : Pipe()
            p.standardInput = inPipe ?? FileHandle.nullDevice
            do { try p.run() } catch { return (-1, error.localizedDescription) }
            if let inPipe, let stdin {
                // write while reading, so a full pipe never blocks either side
                DispatchQueue.global().async {
                    let h = inPipe.fileHandleForWriting
                    try? h.write(contentsOf: stdin)
                    try? h.close()
                }
            }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            p.waitUntilExit()
            return (p.terminationStatus, String(decoding: data, as: UTF8.self))
        }.value
    }
}
