import Foundation
import Testing
@testable import Saidspend

@Suite("Home periods", .tags(.home))
struct HomePeriodsTests {
    @Test func monthCoversTheWholeMonth() throws {
        let periods: HomePeriods = HomePeriods(
            now: try day(2026, 11, 28),
            calendar: testCalendar
        )

        #expect(periods.month.start == (try day(2026, 11, 1, hour: 0)))
        #expect(periods.month.end == (try day(2026, 12, 1, hour: 0)))
        #expect(periods.dayOfMonth == 28)
        #expect(periods.daysInMonth == 30)
    }

    @Test func weekStartsOnTheCalendarsFirstWeekday() throws {
        // Saturday 28 November 2026; the week starts Monday the 23rd.
        let periods: HomePeriods = HomePeriods(
            now: try day(2026, 11, 28),
            calendar: testCalendar
        )

        #expect(periods.week.start == (try day(2026, 11, 23, hour: 0)))
        #expect(periods.week.end == (try day(2026, 11, 30, hour: 0)))
    }

    @Test func todayIsOneDay() throws {
        let periods: HomePeriods = HomePeriods(
            now: try day(2026, 2, 28, hour: 23),
            calendar: testCalendar
        )

        #expect(periods.today.start == (try day(2026, 2, 28, hour: 0)))
        #expect(periods.today.end == (try day(2026, 3, 1, hour: 0)))
    }

    @Test func yearRangeCoversTheYear() throws {
        let periods: HomePeriods = HomePeriods(
            now: try day(2026, 6, 15),
            calendar: testCalendar
        )
        let year: DateInterval = periods.interval(for: .year)

        #expect(year.start == (try day(2026, 1, 1, hour: 0)))
        #expect(year.end == (try day(2027, 1, 1, hour: 0)))
    }
}
