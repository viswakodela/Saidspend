import SwiftUI

/// A centred text button with a chevron right after the text, for opening another screen,
/// such as "See all expenses" under Home's list.
public struct DisclosureButton: View {
    private let title: String
    private let action: () -> Void

    public init(
        _ title: String,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title)
                Image(systemName: "chevron.right")
                    .imageScale(.small)
                    .accessibilityHidden(true)
            }
            .textStyle(.subheadline(color: .label))
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    DisclosureButton("See all expenses") {}
        .padding()
        .background(Color.systemBackground)
}
