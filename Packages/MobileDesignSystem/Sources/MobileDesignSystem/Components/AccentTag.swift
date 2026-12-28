import SwiftUI

/// Small mono text on the accent gradient, such as TODAY $92.33 above a chart bar.
public struct AccentTag: View {
    private let text: String
    private let isCapsule: Bool

    /// `isCapsule` rounds the ends fully, for a tag on its own such as a category.
    public init(
        _ text: String,
        isCapsule: Bool = false
    ) {
        self.text = text
        self.isCapsule = isCapsule
    }

    public var body: some View {
        Text(text)
            .textStyle(.caption2(color: .onAccent))
            .padding(.vertical, isCapsule ? 4 : 3)
            .padding(.horizontal, isCapsule ? 9 : 7)
            .background(.accentGradient, in: isCapsule ? AnyShape(.capsule) : AnyShape(.rect(cornerRadius: 6)))
    }
}

#Preview {
    VStack {
        AccentTag("Today $92.33")
        AccentTag("Food & Dining", isCapsule: true)
    }
    .padding()
    .background(Color.inverseBackground)
}
