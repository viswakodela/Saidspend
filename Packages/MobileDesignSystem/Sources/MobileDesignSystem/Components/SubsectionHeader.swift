import SwiftUI

/// A small mono heading for a group inside a section, with a detail on the right,
/// such as YESTERDAY and $18.75 above that day's expenses.
public struct SubsectionHeader: View {
    private let title: String
    private let detail: String

    public init(
        title: String,
        detail: String
    ) {
        self.title = title
        self.detail = detail
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Text(detail)
        }
        .textStyle(.caption2(color: .secondaryLabel, lineLimit: 1))
        .padding(.top, 12)
        .padding(.bottom, 2)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    VStack {
        SubsectionHeader(
            title: "Yesterday",
            detail: "$18.75"
        )
        SubsectionHeader(
            title: "Tue, Nov 24",
            detail: "$64.18 + €12.00"
        )
    }
    .padding()
    .background(Color.systemBackground)
}
