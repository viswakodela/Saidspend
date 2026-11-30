import SwiftUI

/// An SF Symbol on a 38 pt rounded square, as at the start of an expense row.
public struct IconTile: View {
    private let systemName: String

    public init(systemName: String) {
        self.systemName = systemName
    }

    public var body: some View {
        Image(systemName: systemName)
            .textStyle(.subheadline())
            .frame(width: 38, height: 38)
            .background(.tertiarySystemBackground, in: .rect(cornerRadius: 11))
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        IconTile(systemName: "fork.knife")
        IconTile(systemName: "car")
        IconTile(systemName: "cart")
    }
    .padding()
    .background(Color.systemBackground)
}
