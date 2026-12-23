import SwiftUI

/// A small capsule for picking one option from a row, such as "Nov" in the months on All expenses.
/// The chosen one is filled with the label colour, the rest are grey.
///
/// The capsule is 34 pt tall, inside a 44 pt tall area so it's easy to tap.
public struct Pill: View {
    private let title: String
    private let accessibilityLabel: String
    private let isSelected: Bool
    private let action: () -> Void

    /// Pass `accessibilityLabel` when VoiceOver should say more than the title,
    /// such as "November 2026" for "Nov".
    public init(
        _ title: String,
        accessibilityLabel: String? = nil,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.accessibilityLabel = accessibilityLabel ?? title
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .textStyle(.subheadline(color: isSelected ? .systemBackground : .label, lineLimit: 1))
                .padding(.vertical, 7)
                .padding(.horizontal, 16)
                .frame(minHeight: 34)
                .background(isSelected ? Color.label : Color.tertiarySystemFill, in: .capsule)
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#if DEBUG
private struct PillPreview: View {
    @State private var selected: String = "Nov"

    private let titles: [String] = ["All", "Nov", "Oct", "Sep", "Aug", "Jul", "Jun", "May"]

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(titles, id: \.self) { title in
                    Pill(title, isSelected: title == selected) {
                        selected = title
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        .frame(maxHeight: .infinity)
        .background(Color.systemBackground)
    }
}

#Preview("Light") {
    PillPreview()
}

#Preview("Dark") {
    PillPreview()
        .preferredColorScheme(.dark)
}

#Preview("Accessibility size") {
    PillPreview()
        .environment(\.dynamicTypeSize, .accessibility2)
}
#endif
