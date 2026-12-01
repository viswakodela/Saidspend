import Foundation

/// Keeps digits and the first decimal separator of `locale` (a comma in Germany,
/// a dot in the US), and cuts the fraction to the currency's digits. Anything else,
/// such as letters from an iPad keyboard, is dropped.
public struct AmountInputFormatter: TextInputFormatter {
    private let decimalSeparator: String
    private let fractionDigits: Int

    public init(
        locale: Locale = .current,
        fractionDigits: Int = 2
    ) {
        decimalSeparator = locale.decimalSeparator ?? "."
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
