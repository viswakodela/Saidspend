import Foundation
import SaidspendRepository

/// One day in a list of expenses: a date heading with that day's expenses under it.
struct ExpenseDay: Identifiable, Hashable {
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

    /// The day's heading: "Today", "Yesterday" or "Tue, Nov 24".
    func title(dateRanges: DateRanges) -> String {
        let calendar: Calendar = dateRanges.calendar
        if calendar.isDate(date, inSameDayAs: dateRanges.now) {
            return String(localized: .expenseDayToday)
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: dateRanges.now),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return String(localized: .expenseDayYesterday)
        }
        return shortDate
    }

    /// The heading with its date always shown: "Today · Sat, Nov 28", then "Fri, Nov 27".
    /// A day in another year shows the year too: "Fri, Nov 28, 2025".
    func titleWithDate(dateRanges: DateRanges) -> String {
        if dateRanges.calendar.isDate(date, inSameDayAs: dateRanges.now) {
            return String(localized: .expenseDayTodayWithDate(shortDate))
        }
        guard dateRanges.calendar.isDate(date, equalTo: dateRanges.now, toGranularity: .year) else {
            return dateWithYear
        }
        return shortDate
    }

    private var shortDate: String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    private var dateWithYear: String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year())
    }
}

extension [Expense] {
    /// The expenses grouped by day, the newest day first.
    func groupedByDay(
        calendar: Calendar,
        currencyCode: String
    ) -> [ExpenseDay] {
        let expensesByDay: [Date: [Expense]] = Dictionary(grouping: self) { calendar.startOfDay(for: $0.date) }
        return expensesByDay
            .map { date, expenses in
                let (total, others): (Decimal, [String: Decimal]) = expenses.totals(currencyCode: currencyCode)
                return ExpenseDay(
                    date: date,
                    expenses: expenses.sorted { $0.createdAt > $1.createdAt },
                    total: total,
                    otherCurrencies: others
                )
            }
            .sorted { $0.date > $1.date }
    }
}
