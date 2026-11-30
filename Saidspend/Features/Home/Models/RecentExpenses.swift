import Foundation
import SaidspendRepository

// The expenses Home lists under the chart: the most recent days that have
// any, newest first, from this month plus any of this week's days that fall
// in last month. Future-dated expenses are left out until their day. Totals
// count only the home currency; other currencies are summed separately so
// the screen can show "$64.18 + €12.00".
struct RecentExpenses: Hashable {
    enum Scope: Hashable {
        case today
        case week
        case month
    }

    struct Day: Identifiable, Hashable {
        let date: Date
        let expenses: [Expense]
        let total: Decimal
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

    // The span Home asks the store for: from the start of this week or month,
    // whichever is earlier, to the end of today.
    static func interval(for periods: HomePeriods) -> DateInterval {
        DateInterval(
            start: min(periods.week.start, periods.month.start),
            end: periods.today.end
        )
    }

    static func make(
        from expenses: [Expense],
        periods: HomePeriods,
        currencyCode: String,
        dayLimit: Int = 3
    ) -> RecentExpenses {
        let calendar: Calendar = periods.calendar
        let interval: DateInterval = interval(for: periods)
        let inRange: [Expense] = expenses.filter { $0.date >= interval.start && $0.date < interval.end }
        let byDay: [Date: [Expense]] = Dictionary(grouping: inRange) { calendar.startOfDay(for: $0.date) }
        let days: [Day] = byDay.keys
            .sorted(by: >)
            .prefix(dayLimit)
            .map { date in
                let dayExpenses: [Expense] = (byDay[date] ?? []).sorted { $0.createdAt > $1.createdAt }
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
            scope: scope(of: days, periods: periods),
            days: Array(days),
            total: total,
            otherCurrencies: others,
            totalCount: inRange.count
        )
    }

    private static func scope(
        of days: [Day],
        periods: HomePeriods
    ) -> Scope {
        if days.count == 1, let only = days.first, periods.today.contains(only.date) {
            return .today
        }
        if !days.isEmpty, days.allSatisfy({ periods.week.contains($0.date) }) {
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
