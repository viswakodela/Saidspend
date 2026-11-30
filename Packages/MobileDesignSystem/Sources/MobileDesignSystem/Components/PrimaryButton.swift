import SwiftUI

/// A full-width capsule in the primary button colours, such as "Save expense" or "Add expense".
/// An optional SF Symbol sits before the title. Disabled, it fades to 40%.
public struct PrimaryButton: View {
    @Environment(\.isEnabled) private var isEnabled

    private let title: String
    private let systemName: String?
    private let action: () -> Void

    public init(
        _ title: String,
        systemName: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemName = systemName
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemName {
                    Image(systemName: systemName)
                        .accessibilityHidden(true)
                }
                Text(verbatim: title)
            }
            .textStyle(.headline(color: .onPrimaryButton))
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(.primaryButton, in: .capsule)
            .opacity(isEnabled ? 1 : 0.4)
        }
        .buttonStyle(.plain)
    }
}

#Preview("Light") {
    VStack(spacing: 16) {
        PrimaryButton("Add expense", systemName: "plus") {}
        PrimaryButton("Save expense") {}
            .disabled(true)
    }
    .padding()
    .background(Color.systemBackground)
}

#Preview("Dark") {
    VStack(spacing: 16) {
        PrimaryButton("Add expense", systemName: "plus") {}
        PrimaryButton("Save expense") {}
            .disabled(true)
    }
    .padding()
    .background(Color.systemBackground)
    .preferredColorScheme(.dark)
}
