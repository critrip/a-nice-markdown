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
struct AnyDocNiceGuiApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var conv = Converter.shared

    var body: some Scene {
        Window("AnyDoc Nice Gui", id: "main") {
            ContentView()
                .environmentObject(conv)
                .frame(minWidth: 600, minHeight: 520)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 680, height: 600)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button(tr("About AnyDoc Nice Gui", "Informazioni su AnyDoc Nice Gui")) { Platform.showAbout() }
            }
            CommandGroup(replacing: .newItem) {
                Button(tr("Convert Files or Folders…", "Converti file o cartelle…")) { conv.add(Platform.chooseItems()) }
                    .keyboardShortcut("o")
                Button(tr("Convert from Link…", "Converti da link…")) { conv.urlEntry = true }
                    .keyboardShortcut("l")
                Button(tr("Convert Clipboard", "Converti appunti")) { conv.pasteFromClipboard() }
                    .keyboardShortcut("v", modifiers: [.command, .shift])
            }
            CommandMenu("Markdown") {
                Button(tr("Open Last Destination", "Apri ultima destinazione")) { Platform.openFolder(conv.outDir) }
                    .keyboardShortcut("d", modifiers: [.command, .shift])
                Button(conv.paused ? tr("Start Conversion", "Avvia conversione") : tr("Pause Conversion", "Metti in pausa"))
                    { conv.togglePlay() }
                    .keyboardShortcut(.return, modifiers: [.command])
                Button(tr("Clear Finished", "Togli finiti")) { conv.clearFinished() }
                    .keyboardShortcut(.delete, modifiers: [.command])
                Divider()
                Picker(tr("Appearance", "Aspetto"), selection: $conv.appearance) {
                    Text(tr("Automatic", "Automatico")).tag(Appearance.auto)
                    Text(tr("Light", "Chiaro")).tag(Appearance.light)
                    Text(tr("Dark", "Scuro")).tag(Appearance.dark)
                }
                Picker(tr("Language", "Lingua"), selection: $conv.lang) {
                    Text("English").tag(Lang.en)
                    Text("Italiano").tag(Lang.it)
                }
            }
        }

        Settings {
            SettingsView().environmentObject(conv)
        }
    }
}
