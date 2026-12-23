import SwiftUI

/// The small heading above a card in an inset grouped list, with a detail on the right,
/// such as "Fri, Nov 27" and "$53.60".
public struct GroupedSectionHeader: View {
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
                .textCase(nil)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Text(detail)
                .textCase(nil)
        }
        .textStyle(.footnote(color: .secondaryLabel))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    List {
        Section {
            Text(verbatim: "Row")
                .textStyle(.body())
        } header: {
            GroupedSectionHeader(
                title: "Fri, Nov 27",
                detail: "$53.60"
            )
        }
    }
    .listStyle(.insetGrouped)
}
