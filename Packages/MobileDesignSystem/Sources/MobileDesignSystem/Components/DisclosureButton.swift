import SwiftUI

/// A full-width text button with a chevron on the right, for opening another screen,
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
            HStack {
                Text(title)
                Spacer()
                Image(systemName: "chevron.right")
                    .accessibilityHidden(true)
            }
            .textStyle(.subheadline(color: .label))
            .frame(minHeight: 44)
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
