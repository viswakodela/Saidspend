import SwiftUI

/// The rounded background behind a card. It draws only the fill, border and corner radius;
/// the content, including its padding, is up to the caller.
///
/// ```swift
/// CardBase(style: .inverse, cornerRadius: 22) {
///     chart.padding(14)
/// }
/// ```
public struct CardBase<Content: View>: View {
    public enum Style: Sendable {
        /// `secondarySystemBackground` with an `opaqueSeparator` border. Summary tiles.
        case standard
        /// `accentGradient`, no border. The highlighted summary tile.
        case accent
        /// `inverseBackground`, dark in both light and dark mode. The Home chart card.
        /// Content is drawn in the dark colour scheme so text and native controls stay readable.
        case inverse
        /// No fill, a dashed `tertiaryLabel` border. Empty states and hints.
        case dashed
    }

    private let style: Style
    private let cornerRadius: CGFloat
    private let content: Content

    public init(
        style: Style,
        cornerRadius: CGFloat,
        @ViewBuilder content: () -> Content
    ) {
        self.style = style
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    public var body: some View {
        switch style {
        case .standard:
            content
                .background {
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(.secondarySystemBackground)
                        .strokeBorder(.opaqueSeparator, lineWidth: 1)
                }
        case .accent:
            content
                .background(.accentGradient, in: .rect(cornerRadius: cornerRadius))
        case .inverse:
            content
                .background(.inverseBackground, in: .rect(cornerRadius: cornerRadius))
                .environment(\.colorScheme, .dark)
        case .dashed:
            content
                .overlay {
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .strokeBorder(.tertiaryLabel, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                }
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        CardBase(style: .standard, cornerRadius: 14) {
            Text(verbatim: "Standard")
                .textStyle(.body())
                .padding()
        }
        CardBase(style: .accent, cornerRadius: 14) {
            Text(verbatim: "Accent")
                .textStyle(.body(color: .onAccent))
                .padding()
        }
        CardBase(style: .inverse, cornerRadius: 22) {
            Text(verbatim: "Inverse")
                .textStyle(.body(color: .chartLabel))
                .padding()
        }
        CardBase(style: .dashed, cornerRadius: 18) {
            Text(verbatim: "Dashed")
                .textStyle(.body())
                .padding()
        }
    }
    .padding()
    .background(Color.systemBackground)
}
