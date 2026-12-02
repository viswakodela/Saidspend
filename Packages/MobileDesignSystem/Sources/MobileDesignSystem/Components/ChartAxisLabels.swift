import SwiftUI

/// The small mono labels under a chart on the dark chart card: where it starts, what it shows and
/// where it ends, such as NOV 1 · DAILY SPEND · NOV 30.
public struct ChartAxisLabels: View {
    private let leading: String
    private let center: String
    private let trailing: String

    /// - Parameters:
    ///   - leading: Where the chart starts, such as "Nov 1".
    ///   - center: What the chart shows, such as "Daily spend".
    ///   - trailing: Where the chart ends, such as "Nov 30".
    public init(
        leading: String,
        center: String,
        trailing: String
    ) {
        self.leading = leading
        self.center = center
        self.trailing = trailing
    }

    public var body: some View {
        HStack {
            Text(leading)
            Spacer()
            Text(center)
            Spacer()
            Text(trailing)
        }
        .textStyle(.caption2(color: .chartSecondaryLabel, lineLimit: 1))
    }
}

#Preview {
    ChartAxisLabels(leading: "Nov 1", center: "Daily spend", trailing: "Nov 30")
        .padding()
        .background(Color.inverseBackground)
}
