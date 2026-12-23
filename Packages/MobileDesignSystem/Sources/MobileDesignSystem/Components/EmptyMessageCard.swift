import SwiftUI

/// A dashed card that says why a list is empty and what will fill it.
public struct EmptyMessageCard: View {
    private let title: String
    private let message: String

    public init(
        title: String,
        message: String
    ) {
        self.title = title
        self.message = message
    }

    public var body: some View {
        CardBase(style: .dashed, cornerRadius: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .textCase(.uppercase)
                    .textStyle(.subheadline())
                    .textDesign(.brand)
                Text(message)
                    .textStyle(.callout(color: .secondaryLabel))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
    }
}

#Preview {
    EmptyMessageCard(
        title: "Nothing in November yet",
        message: "Expenses you add this month show up here."
    )
    .padding()
    .background(Color.systemBackground)
}
