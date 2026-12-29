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
        /// Like `grouped`, with several lines under the title and an optional one under the value.
        /// At accessibility text sizes the value moves below the lines.
        case groupedDetails(
            systemName: String,
            title: String,
            details: [String],
            value: String,
            valueDetail: String? = nil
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

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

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
        case .grouped, .groupedDetails: false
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
        case let .groupedDetails(systemName, title, details, value, valueDetail):
            HStack(spacing: 12) {
                IconTile(systemName: systemName)
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 8) {
                        titleAndDetails(title, details: details)
                        valueAndDetail(value, detail: valueDetail, alignment: .leading)
                    }
                    Spacer(minLength: 0)
                } else {
                    titleAndDetails(title, details: details)
                    Spacer(minLength: 8)
                    valueAndDetail(value, detail: valueDetail, alignment: .trailing)
                        .layoutPriority(1)
                }
            }
        }
    }

    private func titleAndDetails(_ title: String, details: [String]) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .textStyle(.subheadline(lineLimit: dynamicTypeSize.isAccessibilitySize ? nil : 1))
            ForEach(details, id: \.self) { detail in
                Text(detail)
                    .textStyle(.footnote(color: .secondaryLabel))
            }
        }
    }

    private func valueAndDetail(
        _ value: String,
        detail: String?,
        alignment: HorizontalAlignment
    ) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            trailingValue(value, color: nil)
            if let detail {
                Text(detail)
                    .textStyle(.footnote(color: .secondaryLabel, lineLimit: 1))
                    .monospacedDigit()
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
        RowItem(
            style: .groupedDetails(
                systemName: "doc.text",
                title: "Phone bill",
                details: ["Every month until Nov 2027", "Next: Mon, Dec 28"],
                value: "−$60.00",
                valueDetail: "Usually $45.00"
            )
        )
    }
    .listStyle(.insetGrouped)
}
