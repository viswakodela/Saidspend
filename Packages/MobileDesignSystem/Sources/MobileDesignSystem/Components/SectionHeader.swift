import SwiftUI

/// A brand uppercase heading with an optional mono detail on the right,
/// such as TODAY · 3 EXPENSES · $92.33.
public struct SectionHeader: View {
    private let title: String
    private let detail: String?

    public init(
        title: String,
        detail: String? = nil
    ) {
        self.title = title
        self.detail = detail
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .textCase(.uppercase)
                .textStyle(.footnote())
                .textDesign(.brand)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let detail {
                Text(detail)
                    .textStyle(.caption2(color: .secondaryLabel, lineLimit: 1))
            }
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        SectionHeader(
            title: "Today",
            detail: "3 expenses · $92.33"
        )
        SectionHeader(title: "Yesterday")
    }
    .padding()
    .background(Color.systemBackground)
}
