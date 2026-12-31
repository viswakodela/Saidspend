import Foundation
import SaidspendShared
import SaidspendTestSupport
import Testing
@testable import Saidspend

@Suite("Date ranges for the chart", .tags(.home))
struct DateRangesChartRangeTests {
    // MARK: - This week, month or year

    @Test
    func thisWeekMonthOrYearForYear_coversTheYear() throws {
        // Given
        let sut: DateRanges = try makeSUT(now: day(2026, 6, 15))

        // When
        let year: DateInterval = sut.thisWeekMonthOrYear(for: .year)

        // Then
        #expect(year.start == (try day(2026, 1, 1, hour: 0)))
        #expect(year.end == (try day(2027, 1, 1, hour: 0)))
    }

    // MARK: - Last week, month or year

    @Test
    func lastWeekMonthOrYearForWeek_coversLastWeek() throws {
        // Given
        let sut: DateRanges = try makeSUT(now: day(2026, 11, 28))

        // When
        let lastWeek: DateInterval = sut.lastWeekMonthOrYear(for: .week)

        // Then
        #expect(lastWeek.start == (try day(2026, 11, 16, hour: 0)))
        #expect(lastWeek.end == (try day(2026, 11, 23, hour: 0)))
    }

    @Test
    func lastWeekMonthOrYearForMonth_coversLastMonth() throws {
        // Given
        let sut: DateRanges = try makeSUT(now: day(2026, 11, 28))

        // When
        let lastMonth: DateInterval = sut.lastWeekMonthOrYear(for: .month)

        // Then
        #expect(lastMonth.start == (try day(2026, 10, 1, hour: 0)))
        #expect(lastMonth.end == (try day(2026, 11, 1, hour: 0)))
    }

    @Test
    func lastWeekMonthOrYearForMonth_coversFebruary_whenTodayIsMarch31() throws {
        // Given
        let sut: DateRanges = try makeSUT(now: day(2026, 3, 31))

        // When
        let lastMonth: DateInterval = sut.lastWeekMonthOrYear(for: .month)

        // Then
        #expect(lastMonth.start == (try day(2026, 2, 1, hour: 0)))
        #expect(lastMonth.end == (try day(2026, 3, 1, hour: 0)))
    }

    @Test
    func lastWeekMonthOrYearForYear_coversLastYear() throws {
        // Given
        let sut: DateRanges = try makeSUT(now: day(2026, 6, 15))

        // When
        let lastYear: DateInterval = sut.lastWeekMonthOrYear(for: .year)

        // Then
        #expect(lastYear.start == (try day(2025, 1, 1, hour: 0)))
        #expect(lastYear.end == (try day(2026, 1, 1, hour: 0)))
    }

    // MARK: - So far

    @Test
    func soFar_keepsAPeriodThatIsOver() throws {
        // Given
        let sut: DateRanges = try makeSUT(now: day(2026, 11, 28))

        // When
        let lastMonth: DateInterval = sut.soFar(sut.lastWeekMonthOrYear(for: .month))

        // Then
        #expect(lastMonth.end == (try day(2026, 11, 1, hour: 0)))
    }

    // MARK: - Helpers

    private func makeSUT(now: Date) -> DateRanges {
        DateRanges(now: now, calendar: testCalendar)
    }
}
