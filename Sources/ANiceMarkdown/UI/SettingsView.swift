import SwiftUI

/// Settings (⌘,): appearance, language, OCR (off / local / Firecrawl), anydoc, about
struct SettingsView: View {
    @EnvironmentObject var conv: Converter

    var body: some View {
        Form {
            Section(L("General")) {
                Picker(L("Appearance"), selection: $conv.appearance) {
                    Text(L("Automatic")).tag(Appearance.auto)
                    Text(L("Light")).tag(Appearance.light)
                    Text(L("Dark")).tag(Appearance.dark)
                }
                .pickerStyle(.segmented)
                Picker(L("Language"), selection: $conv.language) {
                    LanguageMenuItems(languages: conv.languages)
                }
                HStack {
                    Button(L("Open Languages Folder")) { conv.openLanguagesFolder() }
                    Button(L("Reload Languages")) { conv.reloadLanguages() }
                }
                Link(L("Help translate"), destination: Converter.translateURL)
            }

            Section {
                Picker(L("OCR for scanned PDFs"), selection: $conv.ocrMode) {
                    Text(L("Off")).tag(OCRMode.off)
                    Text(L("On this Mac")).tag(OCRMode.local)
                    Text(L("Firecrawl (online)")).tag(OCRMode.firecrawl)
                }
                .pickerStyle(.segmented)
                Text(ocrModeHelp)
                    .font(.caption).foregroundStyle(conv.ocrMode == .firecrawl ? .orange : .secondary)
            } header: {
                Text("OCR")
            }

            Section {
                Picker(L("Parse mode"), selection: $conv.parseMode) {
                    Text(L("Auto")).tag(ParseMode.auto)
                    Text(L("Fast")).tag(ParseMode.fast)
                    Text("OCR").tag(ParseMode.ocr)
                }
                .pickerStyle(.segmented)
                Text(parseModeHelp)
                    .font(.caption).foregroundStyle(.secondary)
                SecureField(L("Firecrawl API key"), text: $conv.apiKey,
                            prompt: Text(L("optional")))
                TextField(L("Firecrawl server"), text: $conv.apiURL,
                          prompt: Text("https://api.firecrawl.dev"))
            } header: {
                Text(L("Firecrawl OCR"))
            } footer: {
                Text(L("Used only when OCR is set to Firecrawl, which never turns on by itself: each time the app starts it is back to the last choice between Off and On this Mac. The API key is kept in the macOS Keychain. Set your own server to use a self-hosted Firecrawl, so documents never leave your network."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("anydoc") {
                LabeledContent(L("Status")) {
                    Text(conv.status).foregroundStyle(conv.cliMissing ? .red : .secondary)
                }
                HStack {
                    Button(L("Check again")) { conv.recheck() }
                    Spacer()
                    Link(L("anydoc on GitHub"), destination: Converter.githubURL)
                }
            }

            Section(L("About")) {
                LabeledContent("A Nice Markdown", value: L("Version %@", Platform.appVersion))
                LabeledContent(L("Author"), value: Converter.author)
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
        .tint(Brand.blue)
    }

    private var ocrModeHelp: String {
        switch conv.ocrMode {
        case .off:
            return L("anydoc reads the text of PDFs on your Mac. Scanned PDFs (pages that are only images) have no text and fail.")
        case .local:
            return L("Scanned PDFs are read by macOS (Vision) on this Mac: nothing is uploaded. Plain text, page by page, without tables or layout.")
        case .firecrawl:
            return L("Scanned PDFs are uploaded in full to Firecrawl Parse. Don't use it with confidential documents.")
        }
    }

    private var parseModeHelp: String {
        switch conv.parseMode {
        case .auto: return L("Extracts the text and uses OCR only where needed.")
        case .fast: return L("Extracts text only, no OCR: quickest.")
        case .ocr: return L("Runs OCR on every page: slowest, for difficult scans.")
        }
    }
}

/// "System default" plus every available language, tagged with the value stored in `Converter.language`
struct LanguageMenuItems: View {
    let languages: [Language]

    var body: some View {
        Text(L("System Default")).tag(Localizer.systemChoice)
        Divider()
        ForEach(languages) { lang in
            Text(lang.name).tag(lang.code)
        }
    }
}
