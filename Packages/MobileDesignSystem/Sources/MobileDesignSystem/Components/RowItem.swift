import SwiftUI

/// A list row with a divider underneath. Each `Style` is a different layout.
public struct RowItem: View {
    public enum Style: Sendable, Hashable {
        /// Icon tile, uppercase title, mono subtitle and a trailing value, such as an expense.
        case standard(
            systemName: String,
            title: String,
            subtitle: String,
            value: String,
            valueColor: Color? = nil
        )
    }

    private let style: Style

    public init(style: Style) {
        self.style = style
    }

    public var body: some View {
        content
            .padding(.vertical, 10)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(.opaqueSeparator)
                    .frame(height: 1)
            }
            .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var content: some View {
        switch style {
        case let .standard(systemName, title, subtitle, value, valueColor):
            HStack(spacing: 12) {
                IconTile(systemName: systemName)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .textCase(.uppercase)
                        .textStyle(.subheadline(lineLimit: 1))
                    Text(subtitle)
                        .textStyle(.caption2(color: .secondaryLabel, lineLimit: 1))
                }
                Spacer(minLength: 8)
                Text(value)
                    .textStyle(.subheadline(color: valueColor, lineLimit: 1))
                    .textDesign(.brand)
                    .monospacedDigit()
            }
        }
    }
}

#Preview {
    VStack(spacing: 0) {
        RowItem(
            style: .standard(
                systemName: "fork.knife",
                title: "Coffee & croissant",
                subtitle: "Corner Café · Food & Dining",
                value: "−$9.40"
            )
        )
        RowItem(
            style: .standard(
                systemName: "car",
                title: "Taxi home",
                subtitle: "City Cab · Transport",
                value: "−$18.75"
            )
        )
        RowItem(
            style: .standard(
                systemName: "doc.text",
                title: "Rent",
                subtitle: "Wed, Dec 30 · Bills & Utilities",
                value: "−$1,200.00",
                valueColor: .secondaryLabel
            )
        )
    }
    .padding()
    .background(Color.systemBackground)
}
