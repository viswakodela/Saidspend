import SwiftUI

/// A glass bar that says what just happened, with one button, such as "Expense deleted" and Undo.
/// Show it with `.glassMessage(item:…)`, which also hides it again.
public struct GlassMessage: View {
    private let message: String
    private let actionTitle: String
    private let action: () -> Void

    public init(
        _ message: String,
        actionTitle: String,
        action: @escaping () -> Void
    ) {
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        glass {
            HStack(spacing: 10) {
                checkmark
                Text(verbatim: message)
                    .textStyle(.subheadline())
                    .frame(maxWidth: .infinity, alignment: .leading)
                actionButton
            }
            .padding(.leading, 16)
            .padding(.trailing, 8)
            .frame(minHeight: 50)
        }
    }

    // MARK: - Pieces

    private var checkmark: some View {
        Image(systemName: "checkmark.circle.fill")
            .symbolRenderingMode(.palette)
            .foregroundStyle(Color.onAccent, Color.tintColor)
            .imageScale(.large)
            .accessibilityHidden(true)
    }

    // The capsule is 36 pt tall, but the button takes taps over 44 pt.
    private var actionButton: some View {
        Button(action: action) {
            Text(verbatim: actionTitle)
                .textStyle(.subheadline(lineLimit: 1))
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(.tertiarySystemFill, in: .capsule)
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    // Half of the 50 pt height, so it looks like a capsule until large text makes it taller.
    @ViewBuilder
    private func glass<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        let shape: RoundedRectangle = RoundedRectangle(cornerRadius: 25)
        if #available(iOS 26, *) {
            content()
                .glassEffect(.regular, in: shape)
        } else {
            content()
                .background(.ultraThinMaterial, in: shape)
                .overlay {
                    shape
                        .strokeBorder(.glassBorder, lineWidth: 1)
                }
        }
    }
}

#Preview("Light") {
    GlassMessage("Expense deleted", actionTitle: "Undo") {}
        .padding()
        .background(Color.systemBackground)
}

#Preview("Dark") {
    GlassMessage("Expense deleted", actionTitle: "Undo") {}
        .padding()
        .background(Color.systemBackground)
        .preferredColorScheme(.dark)
}

#Preview("Accessibility size") {
    GlassMessage("Expense deleted", actionTitle: "Undo") {}
        .padding()
        .background(Color.systemBackground)
        .environment(\.dynamicTypeSize, .accessibility2)
}
