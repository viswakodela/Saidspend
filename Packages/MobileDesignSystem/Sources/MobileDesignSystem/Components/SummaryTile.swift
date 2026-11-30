import SwiftUI

/// A small card with a mono label above a large amount, such as Today / $92.33.
public struct SummaryTile: View {
    public enum Style: Sendable {
        case standard
        /// The gradient tile, for the figure that matters most (the month on Home).
        case accent
    }

    private let title: String
    private let value: String
    private let style: Style

    public init(
        title: String,
        value: String,
        style: Style
    ) {
        self.title = title
        self.value = value
        self.style = style
    }

    public var body: some View {
        CardBase(style: style == .accent ? .accent : .standard, cornerRadius: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .textStyle(.caption2(color: style == .accent ? .onAccent : .secondaryLabel, lineLimit: 1))
                Text(value)
                    .textStyle(.subheadline(color: style == .accent ? .onAccent : .label, lineLimit: 1))
                    .textDesign(.brand)
                    .minimumScaleFactor(0.6)
                    .monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    HStack(spacing: 8) {
        SummaryTile(
            title: "Today",
            value: "$92.33",
            style: .standard
        )
        SummaryTile(
            title: "Month",
            value: "$1,842.30",
            style: .accent
        )
    }
    .padding()
    .background(Color.systemBackground)
}
