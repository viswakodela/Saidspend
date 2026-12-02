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

    /// One day in the list: a date heading with that day's expenses under it.
    struct Day: Identifiable, Hashable {
        /// The day, such as November 28.
        let date: Date
        /// That day's expenses, the most recently added first.
        let expenses: [Expense]
        /// That day's total in the device's currency.
        let total: Decimal
        /// Amounts spent in other currencies, by currency code, such as ["EUR": 12],
        /// shown after the total as "+ €12.00".
        let otherCurrencies: [String: Decimal]

        var id: Date {
            date
        }
    }

    let scope: Scope
    let days: [Day]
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
        dayLimit: Int = 3
    ) -> RecentExpenses {
        let calendar: Calendar = dateRanges.calendar
        let datesTheListCanShow: DateInterval = datesTheListCanShow(for: dateRanges)
        let showableExpenses: [Expense] = expenses.filter {
            $0.date >= datesTheListCanShow.start && $0.date < datesTheListCanShow.end
        }
        let showableExpensesByDay: [Date: [Expense]] = Dictionary(grouping: showableExpenses) { calendar.startOfDay(for: $0.date) }
        let days: [Day] = showableExpensesByDay.keys
            .sorted(by: >)
            .prefix(dayLimit)
            .map { date in
                let dayExpenses: [Expense] = (showableExpensesByDay[date] ?? []).sorted { $0.createdAt > $1.createdAt }
                let (total, others): (Decimal, [String: Decimal]) = sums(of: dayExpenses, currencyCode: currencyCode)
                return Day(
                    date: date,
                    expenses: dayExpenses,
                    total: total,
                    otherCurrencies: others
                )
            }
        let (total, others): (Decimal, [String: Decimal]) = sums(
            of: days.flatMap(\.expenses),
            currencyCode: currencyCode
        )
        return RecentExpenses(
            scope: scope(of: days, dateRanges: dateRanges),
            days: Array(days),
            total: total,
            otherCurrencies: others,
            totalCount: showableExpenses.count
        )
    }

    private static func scope(
        of days: [Day],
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

    private static func sums(
        of expenses: [Expense],
        currencyCode: String
    ) -> (Decimal, [String: Decimal]) {
        var total: Decimal = Decimal.zero
        var others: [String: Decimal] = [:]
        for expense in expenses {
            if expense.currencyCode == currencyCode {
                total += expense.amount
            } else {
                others[expense.currencyCode, default: 0] += expense.amount
            }
        }
        return (total, others)
    }
}
