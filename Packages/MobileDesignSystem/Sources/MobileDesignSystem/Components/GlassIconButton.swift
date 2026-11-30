import SwiftUI

/// A round Liquid Glass button with an SF Symbol, such as the "+" beside the voice bar on Home.
/// Before iOS 26 it falls back to the `glassFill` and `glassBorder` tokens.
public struct GlassIconButton: View {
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
            glass {
                Image(systemName: systemName)
                    .textStyle(.title3())
                    .frame(width: size, height: size)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }

    @ViewBuilder
    private func glass<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        if #available(iOS 26, *) {
            content()
                .glassEffect(.regular.interactive(), in: .circle)
        } else {
            content()
                .background(.glassFill, in: .circle)
                .overlay {
                    Circle()
                        .strokeBorder(.glassBorder, lineWidth: 1)
                }
        }
    }
}

#Preview("Light") {
    GlassIconButton(systemName: "plus", accessibilityLabel: "Add") {}
        .padding()
        .background(.backgroundWash)
}

#Preview("Dark") {
    GlassIconButton(systemName: "plus", accessibilityLabel: "Add") {}
        .padding()
        .background(.backgroundWash)
        .preferredColorScheme(.dark)
}
