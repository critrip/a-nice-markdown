import SwiftUI

/// Settings (⌘,): appearance, language, OCR (off / local / Firecrawl), anydoc, about
struct SettingsView: View {
    @EnvironmentObject var conv: Converter

    var body: some View {
        Form {
            Section(tr("General", "Generali")) {
                Picker(tr("Appearance", "Aspetto"), selection: $conv.appearance) {
                    Text(tr("Automatic", "Automatico")).tag(Appearance.auto)
                    Text(tr("Light", "Chiaro")).tag(Appearance.light)
                    Text(tr("Dark", "Scuro")).tag(Appearance.dark)
                }
                .pickerStyle(.segmented)
                Picker(tr("Language", "Lingua"), selection: $conv.lang) {
                    Text("English").tag(Lang.en)
                    Text("Italiano").tag(Lang.it)
                }
                .pickerStyle(.segmented)
            }

            Section {
                Picker(tr("OCR for scanned PDFs", "OCR per PDF scansionati"), selection: $conv.ocrMode) {
                    Text(tr("Off", "Spento")).tag(OCRMode.off)
                    Text(tr("On this Mac", "Locale (sul Mac)")).tag(OCRMode.local)
                    Text(tr("Firecrawl (online)", "Firecrawl (online)")).tag(OCRMode.firecrawl)
                }
                .pickerStyle(.segmented)
                Text(ocrModeHelp)
                    .font(.caption).foregroundStyle(conv.ocrMode == .firecrawl ? .orange : .secondary)
            } header: {
                Text("OCR")
            }

            Section {
                Picker(tr("Parse mode", "Modalità"), selection: $conv.parseMode) {
                    Text(tr("Auto", "Auto")).tag(ParseMode.auto)
                    Text(tr("Fast", "Veloce")).tag(ParseMode.fast)
                    Text("OCR").tag(ParseMode.ocr)
                }
                .pickerStyle(.segmented)
                Text(parseModeHelp)
                    .font(.caption).foregroundStyle(.secondary)
                SecureField(tr("Firecrawl API key", "Chiave API Firecrawl"), text: $conv.apiKey,
                            prompt: Text(tr("optional", "facoltativa")))
                TextField(tr("Firecrawl server", "Server Firecrawl"), text: $conv.apiURL,
                          prompt: Text("https://api.firecrawl.dev"))
            } header: {
                Text(tr("Firecrawl OCR", "OCR Firecrawl"))
            } footer: {
                Text(tr("""
                    Used only when OCR is set to Firecrawl, which never turns on by itself: each time the app starts \
                    it is back to the last choice between Off and On this Mac. The API key is kept in the macOS Keychain. \
                    Set your own server to use a self-hosted Firecrawl, so documents never leave your network.
                    """, """
                    Valgono solo con l'OCR su Firecrawl, che non si accende mai da solo: a ogni avvio l'app torna \
                    all'ultima scelta tra Spento e Locale. La chiave API resta nel Portachiavi di macOS. \
                    Con un tuo server Firecrawl (self-hosted) i documenti non escono dalla tua rete.
                    """))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("anydoc") {
                LabeledContent(tr("Status", "Stato")) {
                    Text(conv.status).foregroundStyle(conv.cliMissing ? .red : .secondary)
                }
                HStack {
                    Button(tr("Check again", "Ricontrolla")) { conv.recheck() }
                    Spacer()
                    Link(tr("anydoc on GitHub", "anydoc su GitHub"), destination: Converter.githubURL)
                }
            }

            Section(tr("About", "Informazioni")) {
                LabeledContent("AnyDoc Nice Gui", value: tr("Version ", "Versione ") + Platform.appVersion)
                LabeledContent(tr("Author", "Autore"), value: Converter.author)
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
            return tr("anydoc reads the text of PDFs on your Mac. Scanned PDFs (pages that are only images) have no text and fail.",
                      "anydoc legge il testo dei PDF sul tuo Mac. I PDF scansionati (pagine fatte solo di immagini) non hanno testo e danno errore.")
        case .local:
            return tr("Scanned PDFs are read by macOS (Vision, Italian and English) on this Mac: nothing is uploaded. Plain text, page by page, without tables or layout.",
                      "I PDF scansionati li legge macOS (Vision, italiano e inglese) su questo Mac: non viene inviato niente. Testo semplice, pagina per pagina, senza tabelle né impaginazione.")
        case .firecrawl:
            return tr("Scanned PDFs are uploaded in full to Firecrawl Parse. Don't use it with confidential documents.",
                      "I PDF scansionati vengono inviati interi a Firecrawl Parse. Non usarlo con documenti riservati.")
        }
    }

    private var parseModeHelp: String {
        switch conv.parseMode {
        case .auto: return tr("Extracts the text and uses OCR only where needed.", "Estrae il testo e usa l'OCR solo dove serve.")
        case .fast: return tr("Extracts text only, no OCR: quickest.", "Solo estrazione del testo, niente OCR: la più rapida.")
        case .ocr: return tr("Runs OCR on every page: slowest, for difficult scans.", "OCR su ogni pagina: la più lenta, per scansioni difficili.")
        }
    }
}
