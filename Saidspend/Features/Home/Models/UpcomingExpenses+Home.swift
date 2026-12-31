import Foundation
import SaidspendRepository
import SaidspendShared

extension UpcomingExpenses {
    private static let fewestDaysAhead: Int = 7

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
}
