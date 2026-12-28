import SwiftUI

/// A list row. Each `Style` is a different layout.
public struct RowItem: View {
    public enum Style: Sendable, Hashable {
        /// Icon tile, uppercase title, mono subtitle, a trailing value and a divider underneath,
        /// such as an expense on Home.
        case standard(
            systemName: String,
            title: String,
            titleSymbol: TitleSymbol? = nil,
            subtitle: String,
            value: String,
            valueColor: Color? = nil
        )
        /// The same parts in plain iOS text, for a white card in an inset grouped `List`.
        /// It draws no divider, because the list draws its own.
        case grouped(
            systemName: String,
            title: String,
            titleSymbol: TitleSymbol? = nil,
            subtitle: String,
            value: String,
            valueColor: Color? = nil
        )
    }

    /// A small grey symbol right after the title, such as a repeat mark.
    public struct TitleSymbol: Sendable, Hashable {
        let systemName: String
        let accessibilityLabel: String

        public init(systemName: String, accessibilityLabel: String) {
            self.systemName = systemName
            self.accessibilityLabel = accessibilityLabel
        }
    }

    private let style: Style

    public init(style: Style) {
        self.style = style
    }

    public var body: some View {
        content
            .padding(.vertical, 10)
            .overlay(alignment: .bottom) {
                if hasDivider {
                    Rectangle()
                        .fill(.opaqueSeparator)
                        .frame(height: 1)
                }
            }
            .accessibilityElement(children: .combine)
    }

    private var hasDivider: Bool {
        switch style {
        case .standard: true
        case .grouped: false
        }
    }

    @ViewBuilder
    private var content: some View {
        switch style {
        case let .standard(systemName, title, titleSymbol, subtitle, value, valueColor):
            HStack(spacing: 12) {
                IconTile(systemName: systemName)
                VStack(alignment: .leading, spacing: 3) {
                    titleLine(symbol: titleSymbol) {
                        Text(title)
                            .textCase(.uppercase)
                            .textStyle(.subheadline(lineLimit: 1))
                    }
                    Text(subtitle)
                        .textStyle(.caption2(color: .secondaryLabel, lineLimit: 1))
                }
                Spacer(minLength: 8)
                trailingValue(value, color: valueColor)
            }
        case let .grouped(systemName, title, titleSymbol, subtitle, value, valueColor):
            HStack(spacing: 12) {
                IconTile(systemName: systemName)
                VStack(alignment: .leading, spacing: 2) {
                    titleLine(symbol: titleSymbol) {
                        Text(title)
                            .textStyle(.subheadline(lineLimit: 1))
                    }
                    Text(subtitle)
                        .textStyle(.footnote(color: .secondaryLabel, lineLimit: 1))
                }
                Spacer(minLength: 8)
                trailingValue(value, color: valueColor)
            }
        }
    }

    private func titleLine(
        symbol: TitleSymbol?,
        @ViewBuilder title: () -> some View
    ) -> some View {
        HStack(spacing: 6) {
            title()
            if let symbol {
                Image(systemName: symbol.systemName)
                    .textStyle(.caption1(color: .secondaryLabel))
                    .accessibilityLabel(symbol.accessibilityLabel)
            }
        }
    }

    private func trailingValue(
        _ value: String,
        color: Color?
    ) -> some View {
        Text(value)
            .textStyle(.subheadline(color: color, lineLimit: 1))
            .textDesign(.brand)
            .monospacedDigit()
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
                titleSymbol: RowItem.TitleSymbol(systemName: "repeat", accessibilityLabel: "Repeats"),
                subtitle: "Wed, Dec 30 · Bills & Utilities",
                value: "−$1,200.00",
                valueColor: .secondaryLabel
            )
        )
    }
    .padding()
    .background(Color.systemBackground)
}

#Preview("Grouped") {
    List {
        RowItem(
            style: .grouped(
                systemName: "fork.knife",
                title: "Coffee & croissant",
                subtitle: "Corner Café · Food & Dining",
                value: "−$9.40"
            )
        )
        RowItem(
            style: .grouped(
                systemName: "doc.text",
                title: "Rent",
                titleSymbol: RowItem.TitleSymbol(systemName: "repeat", accessibilityLabel: "Repeats"),
                subtitle: "Wed, Dec 30 · Bills & Utilities",
                value: "−$1,200.00",
                valueColor: .secondaryLabel
            )
        )
    }
    .listStyle(.insetGrouped)
}
