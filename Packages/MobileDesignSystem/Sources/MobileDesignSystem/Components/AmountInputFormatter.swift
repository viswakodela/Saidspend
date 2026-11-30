import Foundation

/// Keeps digits and the first decimal separator, and cuts the fraction to the
/// currency's digits. Anything else, such as letters from an iPad keyboard, is dropped.
public struct AmountInputFormatter: TextInputFormatter {
    private let decimalSeparator: String
    private let fractionDigits: Int

    public init(
        decimalSeparator: String = Locale.current.decimalSeparator ?? ".",
        fractionDigits: Int = 2
    ) {
        self.decimalSeparator = decimalSeparator
        self.fractionDigits = fractionDigits
    }

    public func format(_ text: String) -> String {
        var whole: String = ""
        var fraction: String = ""
        var hasSeparator: Bool = false
        for character in text {
            if character.isASCII, character.isNumber {
                if hasSeparator {
                    if fraction.count < fractionDigits {
                        fraction.append(character)
                    }
                } else {
                    whole.append(character)
                }
            } else if String(character) == decimalSeparator, !hasSeparator, fractionDigits > 0 {
                hasSeparator = true
            }
        }
        guard hasSeparator else {
            return whole
        }
        return whole + decimalSeparator + fraction
    }
}
