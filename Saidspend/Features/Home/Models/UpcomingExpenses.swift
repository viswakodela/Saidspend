import Foundation
import SaidspendRepository

/// Expenses dated after today, the soonest first.
/// They count in no other total until their day.
struct UpcomingExpenses: Hashable {
    let expenses: [Expense]
    let total: Decimal
    let otherCurrencies: [String: Decimal]

    var isEmpty: Bool {
        expenses.isEmpty
    }

    static let empty: UpcomingExpenses = UpcomingExpenses(
        expenses: [],
        total: 0,
        otherCurrencies: [:]
    )

    private static let fewestDaysAhead: Int = 7

    /// From tomorrow on, with no end. All expenses shows every one of them.
    static func datesAfterToday(for dateRanges: DateRanges) -> DateInterval {
        DateInterval(start: dateRanges.today.end, end: .distantFuture)
    }

    /// What Home shows: from tomorrow to the end of this month, and always at least the next 7 days, so rent due
    /// on the 1st doesn't stay hidden until it's due.
    ///
    /// - On December 23, the list can show December 24 to 31.
    /// - On December 30, the list can show December 31 to January 6.
    static func datesTheListCanShow(for dateRanges: DateRanges) -> DateInterval {
        let startOfTomorrow: Date = dateRanges.today.end
        let endOfNextDays: Date = dateRanges.calendar.date(
            byAdding: .day,
            value: fewestDaysAhead,
            to: startOfTomorrow
        ) ?? startOfTomorrow
        return DateInterval(
            start: startOfTomorrow,
            end: max(dateRanges.thisMonth.end, endOfNextDays)
        )
    }

    static func make(
        from expenses: [Expense],
        dateRanges: DateRanges,
        currencyCode: String
    ) -> UpcomingExpenses {
        make(
            from: expenses,
            datedIn: datesTheListCanShow(for: dateRanges),
            currencyCode: currencyCode
        )
    }

    static func make(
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
