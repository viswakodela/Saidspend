import MobileDesignSystem
import SwiftUI

// The small heading above each day in Home's recent list: TODAY · $92.33.
struct RecentDayHeaderView: View {
    let label: String
    let total: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Text(total)
        }
        .textStyle(.caption2(color: .secondaryLabel, lineLimit: 1))
        .padding(.top, 12)
        .padding(.bottom, 2)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    VStack {
        RecentDayHeaderView(
            label: "Yesterday",
            total: "$18.75"
        )
        RecentDayHeaderView(
            label: "Tue, Nov 24",
            total: "$64.18 + €12.00"
        )
    }
    .padding()
}
