import Foundation
import SaidspendRepository

/// Expenses dated after today, the soonest first.
/// They count in no other total until their day.
public struct UpcomingExpenses: Hashable {
    public let expenses: [Expense]
    public let total: Decimal
    public let otherCurrencies: [String: Decimal]

    public var isEmpty: Bool {
        expenses.isEmpty
    }

    public static let empty: UpcomingExpenses = UpcomingExpenses(
        expenses: [],
        total: 0,
        otherCurrencies: [:]
    )

    /// From tomorrow on, with no end. All expenses shows every one of them.
    public static func datesAfterToday(for dateRanges: DateRanges) -> DateInterval {
        DateInterval(start: dateRanges.today.end, end: .distantFuture)
    }

    public static func make(
        from expenses: [Expense],
        datedIn dates: DateInterval,
        currencyCode: String
    ) -> UpcomingExpenses {
        let upcoming: [Expense] = expenses
            .filter { $0.date >= dates.start && $0.date < dates.end }
            .sorted { ($0.date, $0.createdAt) < ($1.date, $1.createdAt) }
        let (total, others): (Decimal, [String: Decimal]) = upcoming.totals(currencyCode: currencyCode)
        return UpcomingExpenses(
            expenses: upcoming,
            total: total,
            otherCurrencies: others
        )
    }
}
