import SwiftUI

/// Small mono text on the accent gradient, such as TODAY $92.33 above a chart bar.
public struct AccentTag: View {
    private let text: String

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        Text(text)
            .textStyle(.caption2(color: .onAccent))
            .padding(.vertical, 3)
            .padding(.horizontal, 7)
            .background(.accentGradient, in: .rect(cornerRadius: 6))
    }
}

#Preview {
    AccentTag("Today $92.33")
        .padding()
        .background(Color.inverseBackground)
}
