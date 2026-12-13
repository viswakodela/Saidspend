import SwiftUI

/// A red line under a form that says which field still needs a value, such as
/// "We didn't hear an amount. Type it in to save."
public struct FieldError: View {
    private let message: String

    public init(_ message: String) {
        self.message = message
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "exclamationmark.circle")
                .accessibilityHidden(true)
            Text(verbatim: message)
        }
        .textStyle(.footnote(color: .systemRed))
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Light") {
    FieldError("We didn’t hear an amount. Type it in to save.")
        .padding()
}

#Preview("Dark") {
    FieldError("We didn’t hear an amount. Type it in to save.")
        .padding()
        .preferredColorScheme(.dark)
}
