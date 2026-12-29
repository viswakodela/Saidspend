import Foundation
import SaidspendRepository

extension ExpenseDraft {
    /// The symbol shown before the amount field, such as "$" for USD.
    var currencySymbol: String {
        currencyFormatter.currencySymbol
    }

    /// How many decimals the amount field accepts: 2 for USD, 0 for JPY.
    var currencyFractionDigits: Int {
        currencyFormatter.maximumFractionDigits
    }

    private var currencyFormatter: NumberFormatter {
        let formatter: NumberFormatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        return formatter
    }
}
