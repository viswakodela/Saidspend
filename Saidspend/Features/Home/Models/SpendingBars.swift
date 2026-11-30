import Foundation
import SaidspendRepository

struct SpendingBar: Identifiable, Hashable {
    let start: Date
    let total: Decimal
    let isCurrent: Bool
    let isFuture: Bool

    var id: Date {
        start
    }
}

// Turns the store's daily totals into one bar per slot of the chosen range:
// 7 days for a week, every day of the month, or 12 months for a year. Slots
// with no spending get a zero bar so the chart always has the full range.
enum SpendingBars {
    static func make(
        range: ChartRange,
        periods: HomePeriods,
        dailyTotals: [DailyTotal]
    ) -> [SpendingBar] {
        let calendar: Calendar = periods.calendar
        let interval: DateInterval = periods.interval(for: range)
        let unit: Calendar.Component = range.barUnit

        var bars: [SpendingBar] = []
        var start: Date = interval.start
        while start < interval.end {
            let slotStart: Date = start
            let total: Decimal = dailyTotals
                .filter { calendar.isDate($0.day, equalTo: slotStart, toGranularity: unit) }
                .reduce(Decimal.zero) { $0 + $1.total }
            let isCurrent: Bool = calendar.isDate(periods.now, equalTo: slotStart, toGranularity: unit)
            bars.append(
                SpendingBar(
                    start: slotStart,
                    total: total,
                    isCurrent: isCurrent,
                    isFuture: !isCurrent && slotStart > periods.now
                )
            )
            guard let next = calendar.date(byAdding: unit, value: 1, to: start) else {
                break
            }
            start = next
        }
        return bars
    }
}
