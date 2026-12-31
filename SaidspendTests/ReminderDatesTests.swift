import Foundation
import SaidspendTestSupport
import Testing
import UserNotifications
@testable import Saidspend

@Suite("Reminder dates", .tags(.reminders))
struct ReminderDatesTests {
    // MARK: - Daily

    @Test
    func daily_startsToday_whenTheTimeIsAhead() throws {
        // Given
        let sut: ReminderDates = try makeSUT(now: day(2026, 11, 28, hour: 12))

        // When
        let dates: [DateComponents] = sut.daily(at: eightPM)

        // Then
        #expect(dates.count == 30)
        #expect(dates.first == dayAtEightPM(2026, 11, 28))
        #expect(dates.last == dayAtEightPM(2026, 12, 27))
    }

    @Test
    func daily_startsTomorrow_whenTheTimeHasPassed() throws {
        // Given
        let sut: ReminderDates = try makeSUT(now: day(2026, 11, 28, hour: 20))

        // When
        let dates: [DateComponents] = sut.daily(at: eightPM)

        // Then
        #expect(dates.count == 30)
        #expect(dates.first == dayAtEightPM(2026, 11, 29))
    }

    @Test
    func daily_includesFebruary29_inALeapYear() throws {
        // Given
        let sut: ReminderDates = try makeSUT(now: day(2028, 2, 28))

        // When
        let dates: [DateComponents] = sut.daily(at: eightPM)

        // Then
        #expect(Array(dates.prefix(3)) == [
            dayAtEightPM(2028, 2, 28),
            dayAtEightPM(2028, 2, 29),
            dayAtEightPM(2028, 3, 1),
        ])
    }

    // MARK: - Time zones and clock changes

    // Clocks in New York go forward on March 8, 2026 and back on November 1, 2026.
    @Test(arguments: [(3, 1), (10, 25)])
    func daily_hasEveryDayOnce_whenTheClocksChange(month: Int, firstDay: Int) throws {
        // Given
        let calendar: Calendar = try makeCalendar(timeZone: "America/New_York")
        let now: Date = try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: firstDay)))
        let sut: ReminderDates = makeSUT(now: now, calendar: calendar)

        // When
        let dates: [DateComponents] = sut.daily(at: eightPM)

        // Then
        let days: Set<DateComponents> = Set(dates.map { DateComponents(month: $0.month, day: $0.day) })
        #expect(days.count == 30)
        #expect(dates.allSatisfy { $0.hour == 20 && $0.minute == 0 })
    }

    @Test
    func daily_usesTheDayWhereThePhoneIs() throws {
        // Given
        // 3 PM on November 28 in UTC is already November 29 in Auckland.
        let calendar: Calendar = try makeCalendar(timeZone: "Pacific/Auckland")
        let sut: ReminderDates = makeSUT(now: try day(2026, 11, 28, hour: 15), calendar: calendar)

        // When
        let dates: [DateComponents] = sut.daily(at: eightPM)

        // Then
        #expect(dates.first == dayAtEightPM(2026, 11, 29))
    }

    // No time zone in the parts, so iOS shows each one at that time wherever the phone is then.
    @Test
    func dates_haveNoTimeZone() throws {
        // Given
        let sut: ReminderDates = try makeSUT(now: day(2026, 11, 28))

        // When
        let dates: [DateComponents] = sut.daily(at: eightPM) + sut.monthEnds(at: eightPM) + [sut.everySunday(at: eightPM)]

        // Then
        #expect(dates.allSatisfy { $0.timeZone == nil && $0.calendar == nil })
    }

    // MARK: - Weekly

    @Test
    func everySunday_isDueOnASunday() throws {
        // Given
        let sut: ReminderDates = try makeSUT(now: day(2026, 11, 28))

        // When
        let date: DateComponents = sut.everySunday(at: eightPM)

        // Then
        let trigger: UNCalendarNotificationTrigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
        let nextDate: Date = try #require(trigger.nextTriggerDate())
        let parts: DateComponents = Calendar(identifier: .gregorian).dateComponents([.weekday, .hour], from: nextDate)
        #expect(parts.weekday == 1)
        #expect(parts.hour == 20)
    }

    // MARK: - Month-end

    @Test
    func monthEnds_areTheLastDayOfEachMonth() throws {
        // Given
        let sut: ReminderDates = try makeSUT(now: day(2026, 11, 28))

        // When
        let dates: [DateComponents] = sut.monthEnds(at: eightPM)

        // Then
        #expect(dates.map(\.month) == [11, 12, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10])
        #expect(dates.map(\.day) == [30, 31, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31])
    }

    @Test
    func monthEnds_useFebruary29_inALeapYear() throws {
        // Given
        let sut: ReminderDates = try makeSUT(now: day(2028, 2, 10))

        // When
        let dates: [DateComponents] = sut.monthEnds(at: eightPM)

        // Then
        #expect(dates.first == dayAtEightPM(2028, 2, 29))
    }

    @Test
    func monthEnds_startToday_onTheLastDayBeforeTheTime() throws {
        // Given
        let sut: ReminderDates = try makeSUT(now: day(2026, 11, 30, hour: 12))

        // When
        let dates: [DateComponents] = sut.monthEnds(at: eightPM)

        // Then
        #expect(dates.first == dayAtEightPM(2026, 11, 30))
    }

    @Test
    func monthEnds_startNextMonth_onTheLastDayAfterTheTime() throws {
        // Given
        let sut: ReminderDates = try makeSUT(now: day(2026, 11, 30, hour: 21))

        // When
        let dates: [DateComponents] = sut.monthEnds(at: eightPM)

        // Then
        #expect(dates.count == 12)
        #expect(dates.first == dayAtEightPM(2026, 12, 31))
    }

    // MARK: - Helpers

    private let eightPM: ReminderTime = ReminderTime(hour: 20, minute: 0)

    private func makeSUT(
        now: Date,
        calendar: Calendar = testCalendar
    ) -> ReminderDates {
        ReminderDates(now: now, calendar: calendar)
    }

    private func makeCalendar(timeZone: String) throws -> Calendar {
        var calendar: Calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: timeZone))
        return calendar
    }

    private func dayAtEightPM(
        _ year: Int,
        _ month: Int,
        _ day: Int
    ) -> DateComponents {
        DateComponents(
            year: year,
            month: month,
            day: day,
            hour: 20,
            minute: 0
        )
    }
}
