import SwiftUI

/// A round button with an SF Symbol on the accent gradient, such as the "+" that adds an expense.
public struct AccentIconButton: View {
    private let systemName: String
    private let accessibilityLabel: String
    private let size: CGFloat
    private let action: () -> Void

    public init(
        systemName: String,
        accessibilityLabel: String,
        size: CGFloat = 60,
        action: @escaping () -> Void
    ) {
        self.systemName = systemName
        self.accessibilityLabel = accessibilityLabel
        self.size = size
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .textStyle(.title2(color: .onAccent))
                .frame(width: size, height: size)
                .background(.accentGradient, in: .circle)
                .shadow(color: .accentHalo, radius: 12, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

#Preview("Light") {
    HStack(spacing: 24) {
        AccentIconButton(systemName: "plus", accessibilityLabel: "Add") {}
        AccentIconButton(
            systemName: "mic",
            accessibilityLabel: "Speak",
            size: 80
        ) {}
    }
    .padding()
    .background(Color.systemBackground)
}

#Preview("Dark") {
    AccentIconButton(systemName: "plus", accessibilityLabel: "Add") {}
        .padding()
        .background(Color.systemBackground)
        .preferredColorScheme(.dark)
}
