import Foundation

/// Stops the text at `maximumLength` characters. Anything typed or pasted past it is dropped.
public struct MaximumLengthFormatter: TextInputFormatter {
    private let maximumLength: Int

    public init(_ maximumLength: Int) {
        self.maximumLength = maximumLength
    }

    public func format(_ text: String) -> String {
        String(text.prefix(maximumLength))
    }
}
