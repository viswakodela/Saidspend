import MobileDesignSystem
import SwiftUI

struct NoExpensesYetMessageView: View {
    var body: some View {
        VStack(spacing: 4) {
            Text(.homeChartEmptyTitle)
                .textStyle(.subheadline(color: .chartLabel))
            Text(.homeChartEmptyMessage)
                .textStyle(.caption1(color: .chartSecondaryLabel))
        }
        .multilineTextAlignment(.center)
    }
}

#Preview {
    NoExpensesYetMessageView()
        .padding()
        .background(Color.inverseBackground)
}
