import SwiftUI

/// A card with a grid of SF Symbols to pick one from. The chosen one is filled with the
/// label colour. Each symbol has a 48 pt tap area, and the columns fit the width.
public struct SymbolGrid: View {
    public struct Item: Identifiable, Sendable {
        public let systemName: String
        public let accessibilityLabel: String

        public var id: String {
            systemName
        }

        public init(
            systemName: String,
            accessibilityLabel: String
        ) {
            self.systemName = systemName
            self.accessibilityLabel = accessibilityLabel
        }
    }

    private let items: [Item]
    private let selectedSystemName: String
    private let action: (String) -> Void

    /// `action` gets the `systemName` of the symbol that was tapped.
    public init(
        items: [Item],
        selectedSystemName: String,
        action: @escaping (String) -> Void
    ) {
        self.items = items
        self.selectedSystemName = selectedSystemName
        self.action = action
    }

    public var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 6)], spacing: 6) {
            ForEach(items) { item in
                button(for: item)
            }
        }
        .padding(10)
        .background(.secondarySystemGroupedBackground, in: .rect(cornerRadius: 26))
    }

    private func button(for item: Item) -> some View {
        let isSelected: Bool = item.systemName == selectedSystemName
        return Button {
            action(item.systemName)
        } label: {
            Image(systemName: item.systemName)
                .textStyle(.title3(color: isSelected ? .systemBackground : .label))
                // A bigger symbol would spill out of its 48 pt square.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .frame(width: 48, height: 48)
                .background(isSelected ? Color.label : Color.clear, in: .rect(cornerRadius: 14))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#if DEBUG
private struct SymbolGridPreview: View {
    @State private var selectedSystemName: String = "tag"

    private let items: [SymbolGrid.Item] = [
        "tag",
        "cup.and.saucer",
        "pawprint",
        "dumbbell",
        "gift",
        "gamecontroller",
        "book",
        "house",
    ].map { SymbolGrid.Item(systemName: $0, accessibilityLabel: $0) }

    var body: some View {
        SymbolGrid(items: items, selectedSystemName: selectedSystemName) { systemName in
            selectedSystemName = systemName
        }
        .padding()
        .background(Color.elevatedBackground)
    }
}

#Preview("Light") {
    SymbolGridPreview()
}

#Preview("Dark") {
    SymbolGridPreview()
        .preferredColorScheme(.dark)
}
#endif
