import SwiftUI

/// Sheet shown at every conversion: where and how to save the .md files
struct SaveOptionsView: View {
    @EnvironmentObject var conv: Converter
    let batch: PendingBatch
    @State private var path = ""
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L("Where should the Markdown go?"))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Brand.ink)
                Text(batch.title)
                    .font(.system(size: 12))
                    .foregroundStyle(Brand.grey)
                    .lineLimit(1).truncationMode(.middle)
            }

            VStack(spacing: 10) {
                OptionCard(selected: !nextToOriginal,
                           icon: "folder",
                           title: L("In a folder I choose"),
                           detail: L("The folder is created if it doesn't exist.")) {
                    conv.saveNextToOriginal = false
                }
                if !nextToOriginal { folderOptions }

                if batch.onlyFiles {
                OptionCard(selected: conv.saveNextToOriginal,
                           icon: "doc.on.doc",
                           title: L("Next to each original file"),
                           detail: L("Each .md is saved in the same folder as its source file.")) {
                    conv.saveNextToOriginal = true
                }
                } else {
                    Text(L("Links and clipboard content are always saved in a folder."))
                        .font(.system(size: 11)).foregroundStyle(Brand.grey)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .animation(.easeOut(duration: 0.15), value: conv.saveNextToOriginal)

            HStack(spacing: 10) {
                Image(systemName: "doc.on.doc.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(Brand.grey)
                    .frame(width: 22)
                Text(L("If the .md file already exists"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Brand.ink)
                Spacer(minLength: 8)
                Picker("", selection: $conv.existingFiles) {
                    ForEach(ExistingFiles.allCases, id: \.self) { Text($0.label).tag($0) }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()
            }
            .padding(.horizontal, 14)

            if let error {
                Label(error, systemImage: "exclamationmark.circle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(.red)
            }

            HStack(spacing: 10) {
                Spacer()
                Button(L("Cancel")) { conv.cancelPending() }
                    .buttonStyle(SecondaryButtonStyle())
                    .keyboardShortcut(.cancelAction)
                Button(L("Convert")) { error = conv.confirm(path: path) }
                    .buttonStyle(PrimaryButtonStyle())
                    .keyboardShortcut(.defaultAction)
                    .disabled(!nextToOriginal && path.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 500)
        .background(Brand.bg)
        .tint(Brand.blue)
        .onAppear { path = Platform.abbreviated(conv.outDir) }
    }

    /// "Next to the original" only applies when every item is a file
    private var nextToOriginal: Bool { conv.saveNextToOriginal && batch.onlyFiles }

    private var folderOptions: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                TextField("~/Documents/markdown", text: $path)
                    .font(.system(size: 12, design: .monospaced))
                    .field()
                Button(L("Browse…")) {
                    if let u = Platform.chooseFolder(startingAt: path) { path = Platform.abbreviated(u) }
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            Toggle(isOn: $conv.keepStructure) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Recreate the folder structure"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Brand.ink)
                    Text(conv.keepStructure
                         ? L("Clients/Quotes/offer.docx → <folder>/Clients/Quotes/offer.md")
                         : L("All .md files go straight into the folder."))
                        .font(.system(size: 11))
                        .foregroundStyle(Brand.grey)
                }
            }
            .toggleStyle(.switch)
            .controlSize(.mini)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 4)
        .transition(.opacity)
    }
}

/// Selectable card for a save mode
private struct OptionCard: View {
    let selected: Bool
    let icon: String
    let title: String
    let detail: String
    let action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundStyle(selected ? Brand.blue : Brand.grey)
                    .frame(width: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Brand.ink)
                    Text(detail).font(.system(size: 11)).foregroundStyle(Brand.grey)
                }
                Spacer()
                ZStack {
                    Circle().strokeBorder(selected ? Brand.blue : Brand.line, lineWidth: 1.5)
                    if selected { Circle().fill(Brand.blue).padding(4) }
                }
                .frame(width: 16, height: 16)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(selected ? Brand.blue.opacity(0.05) : (hover ? Brand.surface : Brand.bg)))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(selected ? Brand.blue.opacity(0.6) : Brand.line, lineWidth: selected ? 1.5 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}
