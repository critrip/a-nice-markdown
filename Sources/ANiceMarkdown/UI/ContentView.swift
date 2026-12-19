import SwiftUI

struct ContentView: View {
    @EnvironmentObject var conv: Converter
    @State private var targeted = false

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 28)
                .padding(.top, 38)      // room for the window's traffic lights
                .padding(.bottom, 20)

            dropArea
                .padding(.horizontal, 28)

            if conv.jobs.isEmpty {
                Spacer(minLength: 24)
            } else {
                jobList
            }

            footer
        }
        .background(Brand.bg)
        .tint(Brand.blue)
        .onDrop(of: [.fileURL, .url], isTargeted: $targeted, perform: handleDrop)
        .overlay(alignment: .bottom) {
            if let notice = conv.notice {
                Text(notice)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(Capsule().fill(Brand.blue))
                    .shadow(color: .black.opacity(0.15), radius: 8, y: 2)
                    .padding(.bottom, 64)
                    .padding(.horizontal, 40)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                    .onTapGesture { conv.notice = nil }
            }
        }
        .animation(.easeOut(duration: 0.2), value: conv.notice)
        .sheet(item: $conv.pending) { batch in
            SaveOptionsView(batch: batch).environmentObject(conv)
        }
        .alert(L("Some Markdown files already exist"),
               isPresented: Binding(get: { conv.existingPrompt != nil }, set: { _ in }),
               presenting: conv.existingPrompt) { _ in
            Button(L("Replace")) { conv.resolveExisting(replace: true) }
            Button(L("Keep Both")) { conv.resolveExisting(replace: false) }
                .keyboardShortcut(.defaultAction)
            Button(L("Cancel"), role: .cancel) { conv.resolveExisting(replace: nil) }
        } message: { prompt in
            Text(L("Already in the destination: %d (e.g. “%@”). Replace them, or keep both and number the new ones (“name (2).md”)?",
                   prompt.conflicting.count, prompt.conflicting.first?.destination.lastPathComponent ?? ""))
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 10) {
            Image(nsImage: Platform.appIcon)
                .resizable()
                .frame(width: 32, height: 32)
                .accessibilityHidden(true)
            Text("A Nice Markdown")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Brand.ink)
            Spacer()
            Button {
                if conv.cliMissing { Platform.openURL(Converter.githubURL) }
            } label: {
                HStack(spacing: 6) {
                    Circle().fill(conv.isReady ? Color.green : (conv.cliMissing ? .red : Brand.grey))
                        .frame(width: 6, height: 6)
                    Text(conv.status)
                        .font(.system(size: 11))
                        .foregroundStyle(conv.cliMissing ? Color.red : Brand.grey)
                        .lineLimit(1).truncationMode(.middle)
                }
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(Capsule().fill(Brand.surface))
            }
            .buttonStyle(.plain)
            .help(conv.cliMissing ? L("Open anydoc on GitHub") : conv.status)

            PillPicker(options: [
                .init(value: Appearance.auto, icon: "circle.lefthalf.filled", help: L("Automatic (follows macOS)")),
                .init(value: Appearance.light, icon: "sun.max", help: L("Light")),
                .init(value: Appearance.dark, icon: "moon", help: L("Dark")),
            ], selection: $conv.appearance)

            SettingsLink {
                Image(systemName: "gearshape")
                    .font(.system(size: 13))
                    .foregroundStyle(Brand.grey)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(L("Settings"))
            .accessibilityLabel(L("Settings"))
        }
    }

    // MARK: Drop area

    @ViewBuilder private var dropArea: some View {
        if conv.cliMissing && conv.jobs.isEmpty {
            MissingCLIView()
                .padding(.vertical, 40)
                .frame(maxHeight: .infinity)
                .dropZone(highlighted: false)
        } else if conv.jobs.isEmpty {
            VStack(spacing: 16) {
                ZStack {
                    Circle().fill(Brand.blue.opacity(targeted ? 0.14 : 0.08)).frame(width: 76, height: 76)
                    Image(systemName: "arrow.down.doc")
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(Brand.blue)
                }
                VStack(spacing: 5) {
                    Text(L("Drop files, folders or links here"))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Brand.ink)
                    Text("Word · PowerPoint · Excel · PDF · OpenDocument · RTF · EPUB · CSV")
                        .font(.system(size: 12))
                        .foregroundStyle(Brand.grey)
                    Text(".doc .docx .ppt .pptx .xls .xlsx .odt .odp .ods .rtf .pdf .epub .csv …")
                        .font(.system(size: 12))
                        .foregroundStyle(Brand.grey)
                }
                HStack(spacing: 8) {
                    Button(L("Choose files or folders…"), action: choose)
                        .buttonStyle(PrimaryButtonStyle())
                    pasteButton(compact: false)
                    linkButton(compact: false)
                }
                .padding(.top, 4)
            }
            .padding(.vertical, 40)
            .frame(maxHeight: .infinity)
            .dropZone(highlighted: targeted)
        } else {
            HStack(spacing: 12) {
                Image(systemName: "arrow.down.doc")
                    .font(.system(size: 17, weight: .light))
                    .foregroundStyle(Brand.blue)
                Text(L("Drop more files, folders or links"))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Brand.ink)
                    .lineLimit(1)
                Spacer()
                pasteButton(compact: true)
                linkButton(compact: true)
                Button(L("Choose…"), action: choose)
                    .buttonStyle(SecondaryButtonStyle())
            }
            .padding(.horizontal, 18)
            .frame(height: 60)
            .dropZone(highlighted: targeted)
        }
    }

    private func pasteButton(compact: Bool) -> some View {
        Button { conv.pasteFromClipboard() } label: {
            Label(L("Paste"), systemImage: "doc.on.clipboard")
                .labelStyle(TitleAndIconOrIcon(compact: compact))
        }
        .buttonStyle(SecondaryButtonStyle())
        .accessibilityLabel(L("Paste"))
        .help(L("Convert what's in the clipboard: copied files, links or formatted text (⇧⌘V)"))
    }

    private func linkButton(compact: Bool) -> some View {
        Button { conv.urlEntry = true } label: {
            Label(L("Link"), systemImage: "link")
                .labelStyle(TitleAndIconOrIcon(compact: compact))
        }
        .buttonStyle(SecondaryButtonStyle())
        .accessibilityLabel(L("Convert from a link"))
        .help(L("Convert a document from a link (⌘L)"))
        .popover(isPresented: $conv.urlEntry, arrowEdge: .bottom) { LinkEntryView().environmentObject(conv) }
    }

    // MARK: List

    private var jobList: some View {
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                HStack(spacing: 14) {
                    Text(conv.summary)
                        .font(.system(size: 12))
                        .foregroundStyle(Brand.grey)
                    Spacer()
                    if conv.waitingCount > 0 {
                        LinkButton(title: L("Empty queue")) { conv.clearQueue() }
                    }
                    LinkButton(title: L("Clear finished")) { conv.clearFinished() }
                    if conv.waitingCount > 0 || (conv.hasActiveWork && !conv.paused) {
                        playButton
                    }
                }
                if conv.hasActiveWork {
                    ProgressView(value: conv.progress)
                        .progressViewStyle(.linear)
                        .tint(Brand.blue)
                        .controlSize(.small)
                }
            }
            .padding(.horizontal, 28)
            .padding(.top, 20).padding(.bottom, 6)

            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(conv.jobs) { job in JobRow(job: job) }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
    }

    /// Queue Play / Pause
    @ViewBuilder private var playButton: some View {
        if conv.paused {
            Button {
                conv.start()
            } label: {
                Label(L("Convert %d", conv.waitingCount), systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(!conv.isReady)
        } else {
            Button {
                conv.pause()
            } label: {
                Label(L("Pause"), systemImage: "pause.fill")
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }

    // MARK: Bottom bar

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            if conv.ocrMode == .firecrawl {
                Label(L("With Firecrawl OCR, scanned PDFs are uploaded in full to Firecrawl. Don't use it with confidential documents."),
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(.orange)
            }
            HStack(spacing: 16) {
                Text(L("OCR for scanned PDFs"))
                    .font(.system(size: 12))
                    .foregroundStyle(Brand.ink)
                Picker("OCR", selection: $conv.ocrMode) {
                    Text(L("Off")).tag(OCRMode.off)
                    Text(L("On this Mac")).tag(OCRMode.local)
                    Text("Firecrawl").tag(OCRMode.firecrawl)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .controlSize(.small)
                .fixedSize()
                .help(L("Off: scanned PDFs fail · On this Mac: macOS reads them, nothing is uploaded · Firecrawl: uploaded in full"))
                if conv.ocrMode == .firecrawl {
                    SettingsLink {
                        Text(L("OCR settings…")).font(.system(size: 12))
                    }
                    .buttonStyle(.link)
                }
                Spacer()
                LinkButton(title: Platform.abbreviated(conv.outDir), systemName: "folder") {
                    Platform.openFolder(conv.outDir)
                }
                .help(L("Open last destination"))
            }
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 14)
        .background(Brand.surface)
        .overlay(alignment: .top) { Rectangle().fill(Brand.line).frame(height: 1) }
    }

    // MARK: Actions

    private func choose() {
        let urls = Platform.chooseItems()
        DispatchQueue.main.async { conv.add(urls) } // after the panel has closed
    }

    /// Collects every dropped item, then asks for the options once
    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        let group = DispatchGroup()
        let lock = NSLock()
        var urls: [URL] = []
        for p in providers {
            group.enter()
            _ = p.loadObject(ofClass: URL.self) { url, _ in
                if let url { lock.lock(); urls.append(url); lock.unlock() }
                group.leave()
            }
        }
        group.notify(queue: .main) {
            let collected = urls
            Task { @MainActor in Converter.shared.add(collected) }
        }
        return true
    }
}

/// Shown instead of the drop area when anydoc is not installed
struct MissingCLIView: View {
    @EnvironmentObject var conv: Converter
    @State private var copied = false

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle().fill(Color.red.opacity(0.08)).frame(width: 76, height: 76)
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(.red)
            }
            VStack(spacing: 6) {
                Text(L("anydoc is not installed"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Brand.ink)
                Text(L("A Nice Markdown needs the anydoc command-line tool. Install it with Node.js:"))
                    .font(.system(size: 12))
                    .foregroundStyle(Brand.grey)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 380)
            }
            HStack(spacing: 6) {
                Text(Converter.installCommand)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(Brand.ink)
                    .textSelection(.enabled)
                IconButton(systemName: copied ? "checkmark" : "doc.on.doc", help: L("Copy command")) {
                    Platform.copyText(Converter.installCommand)
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { copied = false }
                }
            }
            .padding(.leading, 12).padding(.trailing, 4).padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Brand.bg))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Brand.line))
            HStack(spacing: 10) {
                Button(L("Check again")) { conv.recheck() }
                    .buttonStyle(SecondaryButtonStyle())
                Button {
                    Platform.openURL(Converter.githubURL)
                } label: {
                    Label(L("Open on GitHub"), systemImage: "arrow.up.right")
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(.top, 4)
        }
        .padding(.horizontal, 24)
    }
}

/// Label with icon and title, or icon only when space is tight
struct TitleAndIconOrIcon: LabelStyle {
    let compact: Bool
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 5) {
            configuration.icon
            if !compact { configuration.title }
        }
    }
}

/// Field to type or paste one or more links to documents
struct LinkEntryView: View {
    @EnvironmentObject var conv: Converter
    @State private var text = ""
    @State private var error: String?
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("Convert from a link"))
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Brand.ink)
            TextField("https://example.com/report.pdf", text: $text, axis: .vertical)
                .lineLimit(1...5)
                .font(.system(size: 12, design: .monospaced))
                .field()
                .focused($focused)
                .onSubmit(convert)
            Text(error ?? L("Links to PDF, Word, Excel, PowerPoint… files. One per line. Web pages are not supported."))
                .font(.system(size: 11))
                .foregroundStyle(error == nil ? Brand.grey : Color.red)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button(L("Cancel")) { conv.urlEntry = false }
                    .buttonStyle(SecondaryButtonStyle())
                    .keyboardShortcut(.cancelAction)
                Button(L("Convert"), action: convert)
                    .buttonStyle(PrimaryButtonStyle())
                    .keyboardShortcut(.defaultAction)
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(16)
        .frame(width: 380)
        .onAppear {
            focused = true
            // if the clipboard already holds a link, suggest it
            if let s = Platform.clipboardString(), s.hasPrefix("http") { text = s }
        }
    }

    private func convert() {
        let t = text
        // validate before closing, so the error stays visible in the popover
        let ok = t.split(whereSeparator: { $0.isWhitespace }).allSatisfy {
            guard let u = URL(string: String($0)) else { return false }
            return ["http", "https"].contains(u.scheme?.lowercased() ?? "") && u.host != nil
        }
        guard ok else {
            error = L("Enter one or more links starting with http:// or https://")
            return
        }
        conv.urlEntry = false
        // the save-options sheet opens once the popover has closed
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { _ = conv.addLinks(t) }
    }
}
