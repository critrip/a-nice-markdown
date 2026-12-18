// macOS-specific code (AppKit, Keychain). The rest of the app is SwiftUI/Foundation.

import AppKit
import SwiftUI
import Security

enum Platform {
    typealias RGBA = (CGFloat, CGFloat, CGFloat, CGFloat)

    static func activate() {
        NSApplication.shared.activate()
    }

    /// Color that adapts to light and dark mode
    static func color(light: RGBA, dark: RGBA) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let c = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: c.0, green: c.1, blue: c.2, alpha: c.3)
        })
    }

    /// Light, dark or follow the system
    static func apply(_ mode: Appearance) {
        switch mode {
        case .auto: NSApp.appearance = nil
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }

    /// Panel to choose files and/or folders to convert
    static func chooseItems() -> [URL] {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.prompt = L("Convert")
        return panel.runModal() == .OK ? panel.urls : []
    }

    /// Panel to choose the destination folder
    static func chooseFolder(startingAt path: String) -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = L("Choose")
        let expanded = (path as NSString).expandingTildeInPath
        if FileManager.default.fileExists(atPath: expanded) {
            panel.directoryURL = URL(fileURLWithPath: expanded, isDirectory: true)
        }
        return panel.runModal() == .OK ? panel.url : nil
    }

    static func open(_ url: URL) {
        NSWorkspace.shared.open(url)
    }

    static func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    static func openFolder(_ url: URL) {
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        NSWorkspace.shared.open(url)
    }

    static func copyToClipboard(contentsOf url: URL) {
        guard let s = try? String(contentsOf: url, encoding: .utf8) else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(s, forType: .string)
    }

    /// "/Users/name/Documents/x" → "~/Documents/x"
    static func abbreviated(_ url: URL) -> String {
        (url.path as NSString).abbreviatingWithTildeInPath
    }

    static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    /// "About A Nice Markdown" panel with the author
    static func showAbout() {
        let credits = NSAttributedString(
            string: L("by %@", Converter.author) + "\n"
                + L("An independent desktop app for anydoc, the document converter by Firecrawl"),
            attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor])
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "A Nice Markdown",
            .credits: credits,
        ])
        NSApp.activate()
    }

    static func openURL(_ url: URL) {
        NSWorkspace.shared.open(url)
    }

    /// What the clipboard holds to convert, in order of preference:
    /// files copied in Finder → links (one per line) → RTF formatted text (e.g. copied from Word, Pages, Mail)
    static func clipboardSources() -> [Source] {
        let pb = NSPasteboard.general
        if let files = pb.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL],
           !files.isEmpty {
            return files.map { .file($0) }
        }
        if let text = pb.string(forType: .string) {
            let lines = text.split(whereSeparator: \.isNewline)
                .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            let links = lines.compactMap { s -> URL? in
                guard let u = URL(string: s), ["http", "https"].contains(u.scheme?.lowercased() ?? ""), u.host != nil else { return nil }
                return u
            }
            if !links.isEmpty, links.count == lines.count { return links.map { .remote($0) } }
        }
        if let rtf = pb.data(forType: .rtf) { return [.clipboard(rtf, format: "rtf")] }
        return []
    }

    static func clipboardString() -> String? {
        NSPasteboard.general.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func copyText(_ s: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(s, forType: .string)
    }

    /// The app icon (from the bundle), for the window header
    static var appIcon: NSImage { NSApp.applicationIconImage ?? NSImage() }

    // MARK: Previous name

    /// Bundle identifier used before the app was renamed from "AnyDoc Nice Gui"
    private static let previousBundleID = "com.anydocnicegui.converter"
    private static let migrationLock = NSLock()
    private static var migrationDone = false

    /// Copies settings and the Firecrawl key saved under the previous name, once, if there are none yet
    static func migrateFromPreviousName() {
        migrationLock.lock(); defer { migrationLock.unlock() }
        guard !migrationDone else { return }
        migrationDone = true
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: "migratedFromPreviousName") == false else { return }
        if let old = defaults.persistentDomain(forName: previousBundleID) {
            for (key, value) in old where defaults.object(forKey: key) == nil {
                defaults.set(value, forKey: key)
            }
        }
        let account = "firecrawl-api-key"
        if keychainRead(account) == nil, let key = keychainRead(account, service: previousBundleID) {
            keychainWrite(account, key)
        }
        defaults.set(true, forKey: "migratedFromPreviousName")
    }

    // MARK: Keychain

    private static let keychainService = "com.critrip.anicemarkdown"

    static func keychainRead(_ account: String, service: String = keychainService) -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrService as String: service,
                                kSecAttrAccount as String: account,
                                kSecReturnData as String: true,
                                kSecMatchLimit as String: kSecMatchLimitOne]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }

    /// Saves the key; an empty string deletes it
    static func keychainWrite(_ account: String, _ value: String) {
        let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                   kSecAttrService as String: keychainService,
                                   kSecAttrAccount as String: account]
        SecItemDelete(base as CFDictionary)
        guard !value.isEmpty else { return }
        var add = base
        add[kSecValueData as String] = Data(value.utf8)
        SecItemAdd(add as CFDictionary, nil)
    }
}
