import Foundation
import SaidspendRepository

extension Decimal {
    public func currency(_ code: String) -> String {
        formatted(.currency(code: code))
    }

    /// The amount followed by what was spent in other currencies, such as "$64.18 + €12.00".
    public func currency(
        _ code: String,
        others: [String: Decimal]
    ) -> String {
        others.keys.sorted().reduce(currency(code)) { text, otherCode in
            String(localized: .homeAmountWithOther(text, (others[otherCode] ?? 0).currency(otherCode)))
        }
    }

    /// The amount rounded to whole units, such as "$1,842".
    public func wholeCurrency(_ code: String) -> String {
        formatted(.currency(code: code).precision(.fractionLength(0)))
    }

    public var doubleValue: Double {
        NSDecimalNumber(decimal: self).doubleValue
    }
}

extension [Expense] {
    /// The total in one currency, with every other currency added up on its own.
    /// $64, $10 and €12 give (74, ["EUR": 12]) for "USD".
    public func totals(currencyCode: String) -> (Decimal, [String: Decimal]) {
        var total: Decimal = Decimal.zero
        var others: [String: Decimal] = [:]
        for expense in self {
            if expense.currencyCode == currencyCode {
                total += expense.amount
            } else {
                others[expense.currencyCode, default: 0] += expense.amount
            }
        }
        return (total, others)
    }
}
