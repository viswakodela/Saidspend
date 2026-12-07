import SwiftUI

/// A 44 pt Liquid Glass capsule with a short title, such as "Type instead" on the voice sheet.
/// Before iOS 26 it falls back to the `glassFill` and `glassBorder` tokens.
public struct GlassButton: View {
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
            glass {
                Text(verbatim: title)
                    .textStyle(.subheadline(lineLimit: 1))
                    .padding(.horizontal, 16)
                    .frame(minHeight: 44)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func glass<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        if #available(iOS 26, *) {
            content()
                .glassEffect(.regular.interactive(), in: .capsule)
        } else {
            content()
                .background(.glassFill, in: .capsule)
                .overlay {
                    Capsule()
                        .strokeBorder(.glassBorder, lineWidth: 1)
                }
        }
    }
}

#Preview("Light") {
    GlassButton("Type instead") {}
        .padding()
        .background(Color.systemBackground)
}

#Preview("Dark") {
    GlassButton("Type instead") {}
        .padding()
        .background(Color.systemBackground)
        .preferredColorScheme(.dark)
}
