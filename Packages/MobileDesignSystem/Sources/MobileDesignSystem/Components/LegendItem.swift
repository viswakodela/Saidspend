import SwiftUI

/// One row of a chart legend: a colour swatch, a name and a value, such as a category and its share.
/// Styled for the dark chart card.
public struct LegendItem: View {
    private let color: Color
    private let title: String
    private let value: String

    /// - Parameters:
    ///   - color: The swatch colour, matching the slice or line it labels, such as `.chart1`.
    ///   - title: What the colour stands for, such as "Groceries".
    ///   - value: Its figure, already formatted, such as "28%" or "$512".
    public init(
        color: Color,
        title: String,
        value: String
    ) {
        self.color = color
        self.title = title
        self.value = value
    }

    public var body: some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 3)
                .fill(color)
                .frame(width: 9, height: 9)
                .accessibilityHidden(true)
            Text(title)
                .textStyle(.caption1(color: .chartLabel, lineLimit: 1))
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(value)
                .textStyle(.caption2(color: .chartSecondaryLabel, lineLimit: 1))
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    VStack(spacing: 6) {
        LegendItem(color: .chart1, title: "Groceries", value: "28%")
        LegendItem(color: .chart2, title: "Food & Dining", value: "21%")
        LegendItem(color: .chart3, title: "Bills & Utilities", value: "18%")
    }
    .padding()
    .background(Color.inverseBackground)
}
