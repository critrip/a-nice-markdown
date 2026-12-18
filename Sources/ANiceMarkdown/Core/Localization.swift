import Foundation

// Interface translations use gettext .po catalogs, one file per language, named with the
// language_COUNTRY convention: `it_IT.po`, `fr_FR.po`, `pt_BR.po`, `zh_CN.po`.
// English is the source language: it is written in the code and needs no file.
//
// Catalogs are read from two folders; a user file wins over a bundled one with the same name:
//   1. A Nice Markdown.app/Contents/Resources/Languages/   (shipped with the app, from `Languages/` in the repo)
//   2. ~/Library/Application Support/A Nice Markdown/Languages/   (added by the user, no rebuild needed)

/// A language the interface can be shown in
struct Language: Identifiable, Hashable {
    /// gettext code, matching the file name: "it_IT", "pt_BR", "zh_CN"
    let code: String
    /// The language's own name: "Italiano", "Deutsch", "中文"
    let name: String
    var id: String { code }

    static let english = Language(code: "en_US", name: "English")
}

/// Loads .po catalogs and translates interface strings. Safe to call from any thread.
final class Localizer: @unchecked Sendable {
    static let shared: Localizer = {
        Platform.migrateFromPreviousName()
        return Localizer()
    }()

    /// UserDefaults value meaning "follow the macOS language"
    static let systemChoice = "system"
    private static let defaultsKey = "language"

    private let lock = NSLock()
    private var files: [String: URL] = [:]
    private var table: [String: String] = [:]
    private(set) var available: [Language] = [.english]

    private init() {
        // 1.0 previews stored "lang" = en / it
        if UserDefaults.standard.string(forKey: Self.defaultsKey) == nil,
           let old = UserDefaults.standard.string(forKey: "lang") {
            UserDefaults.standard.set(old == "it" ? "it_IT" : Self.systemChoice, forKey: Self.defaultsKey)
            UserDefaults.standard.removeObject(forKey: "lang")
        }
        reload()
    }

    /// The saved choice: `systemChoice` or a language code
    var choice: String {
        UserDefaults.standard.string(forKey: Self.defaultsKey) ?? Self.systemChoice
    }

    /// Folder where users can drop extra or updated .po files
    static var userFolder: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("A Nice Markdown/Languages", isDirectory: true)
    }

    private static var bundledFolder: URL? {
        Bundle.main.resourceURL?.appendingPathComponent("Languages", isDirectory: true)
    }

    /// Scans both folders again and re-applies the saved choice
    func reload() {
        var found: [String: URL] = [:]
        for folder in [Self.bundledFolder, Self.userFolder].compactMap({ $0 }) {
            let items = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
            for url in items where url.pathExtension.lowercased() == "po" {
                found[url.deletingPathExtension().lastPathComponent] = url
            }
        }
        found["en_US"] = nil   // English is the source language
        let languageCodes = found.keys.map { Self.languagePart($0) }
        let languages = found.keys.map { code in
            // the country is shown only when two files share a language (e.g. pt_BR and pt_PT)
            let shared = languageCodes.filter { $0 == Self.languagePart(code) }.count > 1
            return Language(code: code, name: Self.nativeName(code, withCountry: shared))
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        lock.lock()
        files = found
        available = [.english] + languages
        lock.unlock()
        apply(choice)
    }

    /// Saves and applies a choice (`systemChoice` or a language code)
    func select(_ choice: String) {
        UserDefaults.standard.set(choice, forKey: Self.defaultsKey)
        apply(choice)
    }

    /// The language actually in use
    var current: Language {
        let code = resolve(choice)
        lock.lock(); defer { lock.unlock() }
        return available.first { $0.code == code } ?? .english
    }

    func translate(_ key: String) -> String {
        lock.lock(); defer { lock.unlock() }
        return table[key] ?? key
    }

    private func apply(_ choice: String) {
        let code = resolve(choice)
        lock.lock()
        let url = files[code]
        lock.unlock()
        let loaded = url.map { POFile.parse(contentsOf: $0) } ?? [:]
        lock.lock()
        table = loaded
        lock.unlock()
    }

    /// `systemChoice` → the first macOS preferred language that has a catalog, else English.
    /// "it-IT" → it_IT; "de-AT" → de_DE (same language, other country); "zh-Hans-CN" → zh_CN;
    /// traditional Chinese ("zh-Hant-…") only matches zh_TW / zh_HK, never simplified zh_CN.
    private func resolve(_ choice: String) -> String {
        let english = Language.english.code
        lock.lock(); let codes = files.keys.sorted(); lock.unlock()
        if choice != Self.systemChoice { return codes.contains(choice) ? choice : english }
        for preferred in Locale.preferredLanguages {
            let locale = Locale(identifier: preferred)
            guard let lang = locale.language.languageCode?.identifier else { continue }
            if lang == "en" { return english }
            let region = locale.region?.identifier
            let script = locale.language.script?.identifier
            if let region, codes.contains(lang + "_" + region) { return lang + "_" + region }
            let sameLanguage = codes.filter { Self.languagePart($0) == lang }
            if lang == "zh" {
                let traditional = script == "Hant" || ["TW", "HK", "MO"].contains(region ?? "")
                let pick = sameLanguage.first { traditional == ["zh_TW", "zh_HK", "zh_MO"].contains($0) }
                if let pick { return pick }
                continue
            }
            if let first = sameLanguage.first { return first }
        }
        return english
    }

    /// "pt_BR" → "pt"
    private static func languagePart(_ code: String) -> String {
        String(code.split(separator: "_").first ?? Substring(code))
    }

    /// "it_IT" → "Italiano", "zh_CN" → "中文"; with the country: "pt_BR" → "Português (Brasil)"
    private static func nativeName(_ code: String, withCountry: Bool) -> String {
        let locale = Locale(identifier: code)
        let name = withCountry
            ? locale.localizedString(forIdentifier: code)
            : locale.localizedString(forLanguageCode: languagePart(code))
        let n = name ?? code
        return n.prefix(1).uppercased(with: locale) + n.dropFirst()
    }
}

/// Translates an interface string: `L("Convert")`
func L(_ key: String) -> String {
    Localizer.shared.translate(key)
}

/// Translates a string with placeholders: `L("Convert %d", count)`.
/// If a translation's placeholders don't match the English ones, the English text is used, so a faulty
/// community file can never crash the app.
func L(_ key: String, _ args: CVarArg...) -> String {
    var format = Localizer.shared.translate(key)
    if POFile.placeholders(format) != POFile.placeholders(key) { format = key }
    return String(format: format, arguments: args)
}

/// Minimal gettext .po reader: msgid / msgstr pairs, multi-line strings, escapes.
/// Fuzzy and empty translations are skipped; plural forms and contexts are not used by this app.
enum POFile {
    static func parse(contentsOf url: URL) -> [String: String] {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
        return parse(text)
    }

    static func parse(_ text: String) -> [String: String] {
        var table: [String: String] = [:]
        var msgid: String? = nil, msgstr: String? = nil
        var field = "", fuzzy = false, nextFuzzy = false

        func flush() {
            if let id = msgid, let str = msgstr, !id.isEmpty, !str.isEmpty, !fuzzy { table[id] = str }
            msgid = nil; msgstr = nil; field = ""
        }

        for raw in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { flush(); continue }
            if line.hasPrefix("#,") { if line.contains("fuzzy") { nextFuzzy = true }; continue }
            if line.hasPrefix("#") { continue }
            if line.hasPrefix("msgid ") {
                flush()
                fuzzy = nextFuzzy; nextFuzzy = false
                msgid = unquote(line.dropFirst(6)); field = "id"
            } else if line.hasPrefix("msgstr ") {
                msgstr = unquote(line.dropFirst(7)); field = "str"
            } else if line.hasPrefix("\"") {
                if field == "id" { msgid = (msgid ?? "") + unquote(Substring(line)) }
                if field == "str" { msgstr = (msgstr ?? "") + unquote(Substring(line)) }
            } else {
                field = ""   // msgctxt, msgid_plural, msgstr[n]: not used
            }
        }
        flush()
        return table
    }

    /// `"Line \"one\"\n"` → `Line "one"` + newline
    private static func unquote(_ s: Substring) -> String {
        var t = s.trimmingCharacters(in: .whitespaces)
        guard t.hasPrefix("\""), t.hasSuffix("\""), t.count >= 2 else { return "" }
        t = String(t.dropFirst().dropLast())
        var out = "", escaping = false
        for c in t {
            if escaping {
                switch c {
                case "n": out.append("\n")
                case "t": out.append("\t")
                default: out.append(c)
                }
                escaping = false
            } else if c == "\\" {
                escaping = true
            } else {
                out.append(c)
            }
        }
        return out
    }

    /// Placeholders in order of type, ignoring positions: "%2$@ … %1$d" → ["%@", "%d"]
    static func placeholders(_ s: String) -> [String] {
        let regex = try! NSRegularExpression(pattern: "%(?:\\d+\\$)?(@|d|ld|lld|i|u|f|s)")
        let ns = s as NSString
        return regex.matches(in: s, range: NSRange(location: 0, length: ns.length))
            .map { "%" + ns.substring(with: $0.range(at: 1)) }
            .sorted()
    }
}

/// App appearance: follow the system, light or dark (UserDefaults "appearance")
enum Appearance: String, CaseIterable {
    case auto, light, dark

    static var saved: Appearance {
        Appearance(rawValue: UserDefaults.standard.string(forKey: "appearance") ?? "") ?? .auto
    }
}
