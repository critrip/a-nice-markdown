import SwiftUI

/// One row of the list: state, name and actions on the created .md
struct JobRow: View {
    @ObservedObject var job: Job
    @EnvironmentObject var conv: Converter   // redraws when the language changes
    @State private var hover = false
    @State private var copied = false

    private var fileName: String { (job.rel as NSString).lastPathComponent }
    private var folder: String { (job.rel as NSString).deletingLastPathComponent }

    var body: some View {
        HStack(spacing: 12) {
            icon.frame(width: 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(fileName)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(job.state == .skipped ? Brand.grey : Brand.ink)
                    .lineLimit(1).truncationMode(.middle)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(job.state == .failed ? Color.red : Brand.grey)
                    .lineLimit(job.state == .failed ? 3 : 1).truncationMode(.middle)
                    .textSelection(.enabled)
            }
            Spacer(minLength: 8)
            if hover && (job.state == .waiting || job.state == .skipped || job.state == .failed) {
                IconButton(systemName: "xmark", help: tr("Remove from list", "Togli dalla lista")) { conv.remove(job) }
            }
            if job.state == .done, let out = job.output {
                HStack(spacing: 2) {
                    IconButton(systemName: "arrow.up.forward.square", help: tr("Open", "Apri")) { Platform.open(out) }
                    IconButton(systemName: copied ? "checkmark" : "doc.on.doc",
                               help: tr("Copy Markdown", "Copia il Markdown")) {
                        Platform.copyToClipboard(contentsOf: out)
                        copied = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { copied = false }
                    }
                    IconButton(systemName: "folder", help: tr("Show in Finder", "Mostra nel Finder")) { Platform.revealInFinder(out) }
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(hover ? Brand.surface : .clear))
        .onHover { hover = $0 }
        .help(job.output?.path ?? job.origin)
    }

    private var subtitle: String {
        let where_ = folder.isEmpty ? "" : " · " + folder
        switch job.state {
        case .waiting: return tr("Queued", "In coda") + where_
        case .running: return (job.message.isEmpty ? tr("Converting…", "Conversione…") : job.message) + where_
        case .done: return job.output.map { Platform.abbreviated($0) } ?? ""
        case .failed: return job.message
        case .skipped: return tr("Unsupported format", "Formato non supportato") + where_
        }
    }

    @ViewBuilder private var icon: some View {
        switch job.state {
        case .waiting: Image(systemName: "circle.dashed").foregroundStyle(Brand.grey.opacity(0.6))
        case .running: ProgressView().controlSize(.small).scaleEffect(0.7)
        case .done: Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.blue)
        case .failed: Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.red)
        case .skipped: Image(systemName: "minus.circle").foregroundStyle(Brand.grey.opacity(0.6))
        }
    }
}
