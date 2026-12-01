import Foundation
import Testing
@testable import Saidspend

@Suite("Home periods", .tags(.home))
struct HomePeriodsTests {
    @Test
    func month_coversTheWholeMonth() throws {
        // When
        let sut: HomePeriods = try makeSUT(now: day(2026, 11, 28))

        // Then
        #expect(sut.month.start == (try day(2026, 11, 1, hour: 0)))
        #expect(sut.month.end == (try day(2026, 12, 1, hour: 0)))
        #expect(sut.dayOfMonth == 28)
        #expect(sut.daysInMonth == 30)
    }

    @Test
    func week_startsOnTheCalendarsFirstWeekday() throws {
        // When
        // Saturday 28 November 2026; the week starts Monday the 23rd.
        let sut: HomePeriods = try makeSUT(now: day(2026, 11, 28))

        // Then
        #expect(sut.week.start == (try day(2026, 11, 23, hour: 0)))
        #expect(sut.week.end == (try day(2026, 11, 30, hour: 0)))
    }

    @Test
    func today_coversOneDay() throws {
        // When
        let sut: HomePeriods = try makeSUT(now: day(2026, 2, 28, hour: 23))

        // Then
        #expect(sut.today.start == (try day(2026, 2, 28, hour: 0)))
        #expect(sut.today.end == (try day(2026, 3, 1, hour: 0)))
    }

    @Test
    func intervalForYear_coversTheYear() throws {
        // Given
        let sut: HomePeriods = try makeSUT(now: day(2026, 6, 15))

        // When
        let year: DateInterval = sut.interval(for: .year)

        // Then
        #expect(year.start == (try day(2026, 1, 1, hour: 0)))
        #expect(year.end == (try day(2027, 1, 1, hour: 0)))
    }

    // MARK: - Helpers

    private func makeSUT(now: Date) -> HomePeriods {
        HomePeriods(now: now, calendar: testCalendar)
    }
}
