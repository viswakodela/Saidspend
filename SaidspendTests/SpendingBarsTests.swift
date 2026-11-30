import Foundation
import SaidspendRepository
import Testing
@testable import Saidspend

@Suite("Spending bars", .tags(.home))
struct SpendingBarsTests {
    private func periods() throws -> HomePeriods {
        HomePeriods(
            now: try day(2026, 11, 28, hour: 15),
            calendar: testCalendar
        )
    }

    @Test func monthHasOneBarPerDay() throws {
        let bars: [SpendingBar] = SpendingBars.make(
            range: .month,
            periods: try periods(),
            dailyTotals: []
        )

        #expect(bars.count == 30)
        #expect(bars.allSatisfy { $0.total == 0 })
    }

    @Test func weekHasSevenBarsAndYearHasTwelve() throws {
        let week: [SpendingBar] = SpendingBars.make(
            range: .week,
            periods: try periods(),
            dailyTotals: []
        )
        let year: [SpendingBar] = SpendingBars.make(
            range: .year,
            periods: try periods(),
            dailyTotals: []
        )

        #expect(week.count == 7)
        #expect(year.count == 12)
    }

    @Test func todayIsCurrentAndLaterDaysAreFuture() throws {
        let bars: [SpendingBar] = SpendingBars.make(
            range: .month,
            periods: try periods(),
            dailyTotals: []
        )

        #expect(bars.filter(\.isCurrent).count == 1)
        #expect(bars[27].isCurrent)
        #expect(!bars[26].isFuture)
        #expect(bars[28].isFuture)
        #expect(bars[29].isFuture)
    }

    @Test func totalsLandOnTheirDay() throws {
        let totals: [DailyTotal] = [
            DailyTotal(day: try day(2026, 11, 3, hour: 0), total: 12.5),
            DailyTotal(day: try day(2026, 11, 28, hour: 0), total: 92.33),
        ]
        let bars: [SpendingBar] = SpendingBars.make(
            range: .month,
            periods: try periods(),
            dailyTotals: totals
        )

        #expect(bars[2].total == 12.5)
        #expect(bars[27].total == 92.33)
        #expect(bars.reduce(Decimal.zero) { $0 + $1.total } == 104.83)
    }

    @Test func yearAddsDaysUpIntoMonths() throws {
        let totals: [DailyTotal] = [
            DailyTotal(day: try day(2026, 3, 2, hour: 0), total: 10),
            DailyTotal(day: try day(2026, 3, 30, hour: 0), total: 15),
            DailyTotal(day: try day(2026, 11, 1, hour: 0), total: 7),
        ]
        let bars: [SpendingBar] = SpendingBars.make(
            range: .year,
            periods: try periods(),
            dailyTotals: totals
        )

        #expect(bars[2].total == 25)
        #expect(bars[10].total == 7)
        #expect(bars[10].isCurrent)
        #expect(bars[11].isFuture)
    }
}
