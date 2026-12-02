import Foundation

extension Decimal {
    func currency(_ code: String) -> String {
        formatted(.currency(code: code))
    }

    /// The amount rounded to whole units, such as "$1,842".
    func wholeCurrency(_ code: String) -> String {
        formatted(.currency(code: code).precision(.fractionLength(0)))
    }

    var doubleValue: Double {
        NSDecimalNumber(decimal: self).doubleValue
    }
}
