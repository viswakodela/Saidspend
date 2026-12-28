import Foundation
import Testing
@testable import Saidspend

@Suite("Date ranges", .tags(.home))
struct DateRangesTests {
    // MARK: - This day, week, month or year

    @Test
    func month_coversTheWholeMonth() throws {
        // When
        let sut: DateRanges = try makeSUT(now: day(2026, 11, 28))

        // Then
        #expect(sut.thisMonth.start == (try day(2026, 11, 1, hour: 0)))
        #expect(sut.thisMonth.end == (try day(2026, 12, 1, hour: 0)))
        #expect(sut.dayOfMonth == 28)
        #expect(sut.daysInMonth == 30)
    }

    @Test
    func week_startsOnTheCalendarsFirstWeekday() throws {
        // When
        // Saturday 28 November 2026; the week starts Monday the 23rd.
        let sut: DateRanges = try makeSUT(now: day(2026, 11, 28))

        // Then
        #expect(sut.thisWeek.start == (try day(2026, 11, 23, hour: 0)))
        #expect(sut.thisWeek.end == (try day(2026, 11, 30, hour: 0)))
    }

    @Test
    func today_coversOneDay() throws {
        // When
        let sut: DateRanges = try makeSUT(now: day(2026, 2, 28, hour: 23))

        // Then
        #expect(sut.today.start == (try day(2026, 2, 28, hour: 0)))
        #expect(sut.today.end == (try day(2026, 3, 1, hour: 0)))
    }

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

    // MARK: - So far

    @Test
    func soFar_endsAtTheEndOfToday() throws {
        // Given
        let sut: DateRanges = try makeSUT(now: day(2026, 11, 28))

        // When
        let monthSoFar: DateInterval = sut.soFar(sut.thisMonth)

        // Then
        #expect(monthSoFar.start == (try day(2026, 11, 1, hour: 0)))
        #expect(monthSoFar.end == (try day(2026, 11, 29, hour: 0)))
    }

    @Test
    func soFar_keepsAPeriodThatIsOver() throws {
        // Given
        let sut: DateRanges = try makeSUT(now: day(2026, 11, 28))

        // When
        let lastMonth: DateInterval = sut.soFar(sut.lastWeekMonthOrYear(for: .month))

        // Then
        #expect(lastMonth.end == (try day(2026, 11, 1, hour: 0)))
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

    // MARK: - Months back

    @Test
    func monthsBackTo_crossesTheYear_newestFirst() throws {
        // Given
        let sut: DateRanges = try makeSUT(now: day(2026, 1, 31))

        // When
        let months: [Date] = try sut.months(backTo: day(2025, 11, 5))

        // Then
        let expected: [Date] = [
            try day(2026, 1, 1, hour: 0),
            try day(2025, 12, 1, hour: 0),
            try day(2025, 11, 1, hour: 0),
        ]
        #expect(months == expected)
    }

    @Test
    func monthsBackTo_isJustThisMonth_whenTheDateIsLater() throws {
        // Given
        let sut: DateRanges = try makeSUT(now: day(2026, 11, 28))

        // When
        let months: [Date] = try sut.months(backTo: day(2026, 12, 5))

        // Then
        #expect(months == [try day(2026, 11, 1, hour: 0)])
    }

    // MARK: - Dates as text

    @Test
    func shortText_leavesOutTheYear_whenItIsThisYear() throws {
        // Given
        let sut: DateRanges = try makeSUT(now: day(2026, 12, 24))
        let date: Date = try day(2026, 12, 31)

        // When
        let text: String = sut.shortText(for: date)

        // Then
        #expect(text == date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
    }

    @Test
    func shortText_showsTheYear_whenItIsNotThisYear() throws {
        // Given
        let sut: DateRanges = try makeSUT(now: day(2026, 12, 24))
        let date: Date = try day(2027, 12, 15)

        // When
        let text: String = sut.shortText(for: date)

        // Then
        #expect(text == date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year()))
    }

    @Test
    func monthAndDay_showsTheYear_onlyWhenItIsNotThisYear() throws {
        // Given
        let sut: DateRanges = try makeSUT(now: day(2026, 12, 24))
        let thisYear: Date = try day(2026, 12, 31)
        let nextYear: Date = try day(2027, 1, 28)

        // Then
        #expect(sut.monthAndDay(for: thisYear) == thisYear.formatted(.dateTime.month(.abbreviated).day()))
        #expect(sut.monthAndDay(for: nextYear) == nextYear.formatted(.dateTime.month(.abbreviated).day().year()))
    }

    // MARK: - Helpers

    private func makeSUT(now: Date) -> DateRanges {
        DateRanges(now: now, calendar: testCalendar)
    }
}
