import SwiftUI

/// Brand colors: white, electric blue, grey. Each one has a dark-mode variant.
enum Brand {
    static let blue = Platform.color(light: (0.04, 0.42, 1.0, 1), dark: (0.16, 0.50, 1.0, 1))     // electric blue
    static let grey = Platform.color(light: (0.45, 0.48, 0.53, 1), dark: (0.58, 0.61, 0.66, 1))   // secondary text
    static let ink = Platform.color(light: (0.11, 0.12, 0.14, 1), dark: (0.93, 0.94, 0.95, 1))    // primary text
    static let bg = Platform.color(light: (1, 1, 1, 1), dark: (0.105, 0.11, 0.12, 1))              // window background
    static let surface = Platform.color(light: (0.965, 0.97, 0.978, 1), dark: (0.15, 0.155, 0.17, 1)) // subtle backgrounds
    static let line = Platform.color(light: (0, 0, 0, 0.08), dark: (1, 1, 1, 0.10))               // borders and dividers
}

/// Drop zone for files
struct DropZoneModifier: ViewModifier {
    var highlighted: Bool
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(highlighted ? Brand.blue.opacity(0.06) : Brand.surface))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(highlighted ? Brand.blue : Brand.line,
                              style: StrokeStyle(lineWidth: highlighted ? 1.5 : 1, dash: highlighted ? [] : [6, 4])))
            .animation(.easeOut(duration: 0.15), value: highlighted)
    }
}

extension View {
    func dropZone(highlighted: Bool) -> some View { modifier(DropZoneModifier(highlighted: highlighted)) }
    func field() -> some View { modifier(FieldStyle()) }
}

/// Primary button: solid blue
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Brand.blue.opacity(!isEnabled ? 0.35 : configuration.isPressed ? 0.8 : 1)))
            .contentShape(Rectangle())
    }
}

/// Secondary button: plain with a thin border
struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Brand.ink.opacity(isEnabled ? 1 : 0.4))
            .padding(.horizontal, 14).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(configuration.isPressed ? Brand.surface : Brand.bg))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Brand.line))
            .contentShape(Rectangle())
    }
}

/// Text-only button, grey turning blue on hover
struct LinkButton: View {
    let title: String
    var systemName: String? = nil
    let action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let systemName { Image(systemName: systemName) }
                Text(title).lineLimit(1).truncationMode(.middle)
            }
            .font(.system(size: 12))
            .foregroundStyle(hover ? Brand.blue : Brand.grey)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}

/// Small icon button (row actions)
struct IconButton: View {
    let systemName: String
    let help: String
    let action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(hover ? Brand.blue : Brand.grey)
                .frame(width: 28, height: 26)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(hover ? Brand.blue.opacity(0.08) : .clear))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .help(help)
        .accessibilityLabel(help)
    }
}

/// Text field with a thin border
struct FieldStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Brand.bg))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Brand.line))
    }
}

/// Pill picker (language, appearance): text or icon for each option
struct PillPicker<T: Hashable>: View {
    struct Option {
        let value: T
        var text: String? = nil
        var icon: String? = nil
        let help: String
    }
    let options: [Option]
    @Binding var selection: T

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { o in
                let on = selection == o.value
                Button { selection = o.value } label: {
                    Group {
                        if let icon = o.icon { Image(systemName: icon).font(.system(size: 10, weight: .semibold)) }
                        else { Text(o.text ?? "").font(.system(size: 10, weight: .semibold)) }
                    }
                    .foregroundStyle(on ? .white : Brand.grey)
                    .frame(width: 26, height: 20)
                    .background(Capsule().fill(on ? Brand.blue : .clear))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .help(o.help)
                .accessibilityLabel(o.help)
            }
        }
        .padding(2)
        .background(Capsule().fill(Brand.surface))
        .animation(.easeOut(duration: 0.15), value: selection)
    }
}
