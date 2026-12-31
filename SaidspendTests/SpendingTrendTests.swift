import Foundation
import SaidspendRepository
import SaidspendShared
import SaidspendTestSupport
import Testing
@testable import Saidspend

// Every test runs on Saturday, November 28, 2026.
@Suite("Spending trend", .tags(.home))
struct SpendingTrendTests {
    // MARK: - Number of points

    @Test
    func init_runsThisMonthUntilToday_andLastMonthInFull() throws {
        // When
        let sut: SpendingTrend = try makeSUT(range: .month)

        // Then
        #expect(sut.thisWeekMonthOrYearSoFar.count == 28)
        #expect(sut.lastWeekMonthOrYear.count == 31)
        #expect(sut.numberOfDaysOrMonths == 31)
    }

    @Test
    func init_runsThisWeekUntilToday_andLastWeekInFull() throws {
        // When
        let sut: SpendingTrend = try makeSUT(range: .week)

        // Then
        #expect(sut.thisWeekMonthOrYearSoFar.count == 6)
        #expect(sut.lastWeekMonthOrYear.count == 7)
        #expect(sut.numberOfDaysOrMonths == 7)
    }

    @Test
    func init_hasOnePointPerMonth_whenRangeIsYear() throws {
        // When
        let sut: SpendingTrend = try makeSUT(range: .year)

        // Then
        #expect(sut.thisWeekMonthOrYearSoFar.count == 11)
        #expect(sut.lastWeekMonthOrYear.count == 12)
        #expect(sut.numberOfDaysOrMonths == 12)
    }

    // MARK: - Running totals

    @Test
    func init_addsUpRunningTotals() throws {
        // When
        let sut: SpendingTrend = try makeSUT(
            range: .month,
            thisWeekMonthOrYear: [
                DailyTotal(day: try day(2026, 11, 2, hour: 0), total: 10),
                DailyTotal(day: try day(2026, 11, 5, hour: 0), total: 5),
            ]
        )

        // Then
        #expect(sut.thisWeekMonthOrYearSoFar.map(\.runningTotal).prefix(5) == [0, 10, 10, 10, 15])
        #expect(sut.thisWeekMonthOrYearSoFar.last?.runningTotal == 15)
    }

    @Test
    func init_placesLastMonthByDayNumber() throws {
        // When
        let sut: SpendingTrend = try makeSUT(
            range: .month,
            lastWeekMonthOrYear: [
                DailyTotal(day: try day(2026, 10, 31, hour: 0), total: 7),
            ]
        )

        // Then
        #expect(sut.lastWeekMonthOrYear[29].runningTotal == 0)
        #expect(sut.lastWeekMonthOrYear[30].runningTotal == 7)
    }

    @Test
    func init_leavesOutSpendingAfterToday() throws {
        // When
        let sut: SpendingTrend = try makeSUT(
            range: .month,
            thisWeekMonthOrYear: [
                DailyTotal(day: try day(2026, 11, 3, hour: 0), total: 10),
                DailyTotal(day: try day(2026, 11, 30, hour: 0), total: 50),
            ]
        )

        // Then
        #expect(sut.thisWeekMonthOrYearSoFar.last?.runningTotal == 10)
    }

    // MARK: - Helpers

    private func makeSUT(
        range: ChartRange,
        thisWeekMonthOrYear: [DailyTotal] = [],
        lastWeekMonthOrYear: [DailyTotal] = []
    ) throws -> SpendingTrend {
        SpendingTrend(
            for: range,
            dateRanges: DateRanges(
                now: try day(2026, 11, 28),
                calendar: testCalendar
            ),
            thisWeekMonthOrYearDailyTotals: thisWeekMonthOrYear,
            lastWeekMonthOrYearDailyTotals: lastWeekMonthOrYear
        )
    }
}
