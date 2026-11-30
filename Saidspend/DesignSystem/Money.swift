import Foundation

extension Decimal {
    func currency(_ code: String) -> String {
        formatted(.currency(code: code))
    }

    var doubleValue: Double {
        NSDecimalNumber(decimal: self).doubleValue
    }
}
