import Foundation
import SaidspendRepository

// The expenses Home lists under the chart: the most recent days that have
// any, newest first, from this month plus any of this week's days that fall
// in last month. Future-dated expenses are left out until their day. Totals
// count only the home currency; other currencies are summed separately so
// the screen can show "$64.18 + €12.00".
struct RecentExpenses: Hashable {
    /// How far back the listed days reach. Picks the list's heading.
    enum Scope: Hashable {
        /// Only today has expenses: "TODAY · 3 EXPENSES".
        case today
        /// Every listed day is in this week: "THIS WEEK · 5 EXPENSES".
        case week
        /// The days go back further in the month: "THIS MONTH · 8 EXPENSES".
        case month
    }

    let scope: Scope
    let days: [ExpenseDay]
    let total: Decimal
    let otherCurrencies: [String: Decimal]
    let totalCount: Int

    var count: Int {
        days.reduce(0) { $0 + $1.expenses.count }
    }

    var hasMore: Bool {
        totalCount > count
    }

    var isEmpty: Bool {
        days.isEmpty
    }

    /// The most days Home lists. "See all expenses" shows once more days than this have expenses.
    static let dayLimit: Int = 3

    static let empty: RecentExpenses = RecentExpenses(
        scope: .month,
        days: [],
        total: 0,
        otherCurrencies: [:],
        totalCount: 0
    )

    /// The dates the recent list can show: from the start of this week or this month, whichever
    /// comes first, up to the end of today. Expenses dated after today wait until their day.
    ///
    /// Most of the month, the month starts first:
    /// - On Thursday, November 19, the list can show November 1 to November 19.
    ///
    /// In the first days of a month, this week can start in last month. Those days stay, so
    /// yesterday's expenses don't vanish at midnight on the 1st:
    /// - On Tuesday, December 1 (the week started Monday, November 30), the list can show
    ///   November 30 and December 1. Monday's expenses still appear under YESTERDAY.
    static func datesTheListCanShow(for dateRanges: DateRanges) -> DateInterval {
        DateInterval(
            start: min(dateRanges.thisWeek.start, dateRanges.thisMonth.start),
            end: dateRanges.today.end
        )
    }

    static func make(
        from expenses: [Expense],
        dateRanges: DateRanges,
        currencyCode: String,
        dayLimit: Int = RecentExpenses.dayLimit
    ) -> RecentExpenses {
        let datesTheListCanShow: DateInterval = datesTheListCanShow(for: dateRanges)
        let showableExpenses: [Expense] = expenses.filter {
            $0.date >= datesTheListCanShow.start && $0.date < datesTheListCanShow.end
        }
        let days: [ExpenseDay] = Array(
            showableExpenses
                .groupedByDay(calendar: dateRanges.calendar, currencyCode: currencyCode)
                .prefix(dayLimit)
        )
        let (total, others): (Decimal, [String: Decimal]) = days.flatMap(\.expenses).totals(currencyCode: currencyCode)
        return RecentExpenses(
            scope: scope(of: days, dateRanges: dateRanges),
            days: days,
            total: total,
            otherCurrencies: others,
            totalCount: showableExpenses.count
        )
    }

    private static func scope(
        of days: [ExpenseDay],
        dateRanges: DateRanges
    ) -> Scope {
        if days.count == 1, let only = days.first, dateRanges.today.contains(only.date) {
            return .today
        }
        if !days.isEmpty, days.allSatisfy({ dateRanges.thisWeek.contains($0.date) }) {
            return .week
        }
        return .month
    }
}
