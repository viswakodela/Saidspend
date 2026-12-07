import SwiftUI

/// A Liquid Glass capsule with a short title, such as "Type instead" or "Discard" on the voice sheet.
/// Before iOS 26 it falls back to the `glassFill` and `glassBorder` tokens.
public struct GlassButton: View {
    public enum Size: Sendable {
        /// 44 pt tall with a `subheadline` title, such as "Type instead".
        case regular
        /// 52 pt tall with a `headline` title, to sit beside a `PrimaryButton`, such as "Discard".
        case large
    }

    private let title: String
    private let size: Size
    private let fillsWidth: Bool
    private let action: () -> Void

    /// Pass `fillsWidth: true` to stretch it across its container, such as a full-width
    /// "Type it instead" under a `PrimaryButton`.
    public init(
        _ title: String,
        size: Size = .regular,
        fillsWidth: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.size = size
        self.fillsWidth = fillsWidth
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            glass {
                Text(verbatim: title)
                    .textStyle(size == .large ? .headline(lineLimit: 1) : .subheadline(lineLimit: 1))
                    .padding(.horizontal, size == .large ? 22 : 16)
                    .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: size == .large ? 52 : 44)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func glass<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        if #available(iOS 26, *) {
            content()
                .glassEffect(.regular.interactive(), in: .capsule)
        } else {
            content()
                .background(.glassFill, in: .capsule)
                .overlay {
                    Capsule()
                        .strokeBorder(.glassBorder, lineWidth: 1)
                }
        }
    }
}

#Preview("Light") {
    VStack(spacing: 16) {
        GlassButton("Type instead") {}
        GlassButton("Discard", size: .large) {}
        GlassButton("Type it instead", size: .large, fillsWidth: true) {}
    }
    .padding()
        .background(Color.systemBackground)
}

#Preview("Dark") {
    GlassButton("Type instead") {}
        .padding()
        .background(Color.systemBackground)
        .preferredColorScheme(.dark)
}
