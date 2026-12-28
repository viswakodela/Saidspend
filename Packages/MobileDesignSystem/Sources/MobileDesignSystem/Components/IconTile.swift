import SwiftUI

/// An SF Symbol on a rounded square, as at the start of an expense row.
public struct IconTile: View {
    public enum Style: Sendable {
        /// 38 pt on `tertiarySystemBackground`, for a row.
        case standard
        /// 56 pt on the label colour, for the heading of a detail screen.
        case large
    }

    private let systemName: String
    private let style: Style

    public init(
        systemName: String,
        style: Style = .standard
    ) {
        self.systemName = systemName
        self.style = style
    }

    public var body: some View {
        tile
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var tile: some View {
        switch style {
        case .standard:
            Image(systemName: systemName)
                .textStyle(.subheadline())
                .frame(width: 38, height: 38)
                .background(.tertiarySystemBackground, in: .rect(cornerRadius: 11))
        case .large:
            Image(systemName: systemName)
                .textStyle(.title2(color: .systemBackground))
                .frame(width: 56, height: 56)
                .background(.label, in: .rect(cornerRadius: 16))
        }
    }
}

#Preview {
    HStack {
        IconTile(systemName: "fork.knife")
        IconTile(systemName: "car")
        IconTile(systemName: "cart")
        IconTile(systemName: "fork.knife", style: .large)
    }
    .padding()
    .background(Color.systemBackground)
}
