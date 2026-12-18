import SwiftUI
import AppKit

/// Files dropped on the Dock icon or opened with "Open With…"
final class AppDelegate: NSObject, NSApplicationDelegate {
    func application(_ application: NSApplication, open urls: [URL]) {
        Task { @MainActor in Converter.shared.add(urls) }
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct ANiceMarkdownApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var conv = Converter.shared

    var body: some Scene {
        Window("A Nice Markdown", id: "main") {
            ContentView()
                .environmentObject(conv)
                .frame(minWidth: 600, minHeight: 520)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 680, height: 600)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button(L("About A Nice Markdown")) { Platform.showAbout() }
            }
            CommandGroup(replacing: .newItem) {
                Button(L("Convert Files or Folders…")) { conv.add(Platform.chooseItems()) }
                    .keyboardShortcut("o")
                Button(L("Convert from Link…")) { conv.urlEntry = true }
                    .keyboardShortcut("l")
                Button(L("Convert Clipboard")) { conv.pasteFromClipboard() }
                    .keyboardShortcut("v", modifiers: [.command, .shift])
            }
            CommandMenu("Markdown") {
                Button(L("Open Last Destination")) { Platform.openFolder(conv.outDir) }
                    .keyboardShortcut("d", modifiers: [.command, .shift])
                Button(conv.paused ? L("Start Conversion") : L("Pause Conversion"))
                    { conv.togglePlay() }
                    .keyboardShortcut(.return, modifiers: [.command])
                Button(L("Clear Finished")) { conv.clearFinished() }
                    .keyboardShortcut(.delete, modifiers: [.command])
            }
            CommandGroup(before: .toolbar) {
                Picker(L("Appearance"), selection: $conv.appearance) {
                    Text(L("Automatic")).tag(Appearance.auto)
                    Text(L("Light")).tag(Appearance.light)
                    Text(L("Dark")).tag(Appearance.dark)
                }
                Menu(L("Language")) {
                    Picker(L("Language"), selection: $conv.language) {
                        LanguageMenuItems(languages: conv.languages)
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                    Divider()
                    Button(L("Open Languages Folder…")) { conv.openLanguagesFolder() }
                    Button(L("Reload Languages")) { conv.reloadLanguages() }
                }
                Divider()
            }
        }

        Settings {
            SettingsView().environmentObject(conv)
        }
    }
}
