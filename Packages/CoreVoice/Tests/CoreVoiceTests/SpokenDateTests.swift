import Foundation
import SaidspendTestSupport
import Testing
@testable import CoreVoice

@Suite("Spoken date", .tags(.voice))
struct SpokenDateTests {
    // MARK: - Relative days

    @Test(arguments: [
        ("yesterday", (2026, 12, 12)),
        ("last night", (2026, 12, 12)),
        ("the day before yesterday", (2026, 12, 11)),
        ("3 days ago", (2026, 12, 10)),
        ("three days ago", (2026, 12, 10)),
        ("a week ago", (2026, 12, 6)),
        ("two weeks ago", (2026, 11, 29)),
        ("a couple of days ago", (2026, 12, 11)),
        ("a couple days ago", (2026, 12, 11)),
        ("a couple of weeks ago", (2026, 11, 29)),
    ])
    func value_readsRelativeDays(phrase: String, expected: (Int, Int, Int)) {
        // When
        let date: Date? = makeSUT(phrase)

        // Then
        #expect(date == day(expected))
    }

    @Test(arguments: ["today", "this morning", "tonight"])
    func value_isNow_forToday(phrase: String) {
        // When
        let date: Date? = makeSUT(phrase)

        // Then
        #expect(date == Self.now)
    }

    // MARK: - Weekdays

    @Test(arguments: [
        ("on Tuesday", (2026, 12, 8)),
        ("last Friday", (2026, 12, 11)),
        ("Tuesday morning", (2026, 12, 8)),
        ("on Monday", (2026, 12, 7)),
        ("on Saturday", (2026, 12, 12)),
    ])
    func value_readsTheMostRecentWeekday(phrase: String, expected: (Int, Int, Int)) {
        // When
        let date: Date? = makeSUT(phrase)

        // Then
        #expect(date == day(expected))
    }

    @Test
    func value_isAWeekAgo_whenTheWeekdayIsToday() {
        // Given: Self.now is a Sunday.

        // When
        let date: Date? = makeSUT("on Sunday")

        // Then
        #expect(date == day((2026, 12, 6)))
    }

    // MARK: - Calendar dates

    @Test(arguments: [
        ("December 5", (2026, 12, 5)),
        ("December 30", (2025, 12, 30)),
        ("Dec 30th", (2025, 12, 30)),
        ("30th of December", (2025, 12, 30)),
        ("December 30 2024", (2024, 12, 30)),
        ("February 29", (2024, 2, 29)),
        ("the 5th", (2026, 12, 5)),
        ("the 20th", (2026, 11, 20)),
        ("the 31st", (2026, 10, 31)),
    ])
    func value_readsCalendarDates(phrase: String, expected: (Int, Int, Int)) {
        // When
        let date: Date? = makeSUT(phrase)

        // Then
        #expect(date == day(expected))
    }

    @Test(arguments: [
        ("November thirty", (2026, 11, 30)),
        ("November thirtieth", (2026, 11, 30)),
        ("November twenty-one", (2026, 11, 21)),
        ("the twenty-first of November", (2026, 11, 21)),
        ("December fifth", (2026, 12, 5)),
        ("the first", (2026, 12, 1)),
    ])
    func value_readsDaysSaidAsWords(phrase: String, expected: (Int, Int, Int)) {
        // When
        let date: Date? = makeSUT(phrase)

        // Then
        #expect(date == day(expected))
    }

    // MARK: - Nothing to read

    @Test(arguments: ["", "sometime", "tomorrow", "next Friday", "February 30", "February thirty", "November 31st", "November thirty first"])
    func value_isNil_whenNoPastDayCanBeRead(phrase: String) {
        // When
        let date: Date? = makeSUT(phrase)

        // Then
        #expect(date == nil)
    }

    @Test(arguments: ["on Black Friday", "Cyber Monday", "Good Friday"])
    func value_isNil_forANamedDay(phrase: String) {
        // When
        let date: Date? = makeSUT(phrase)

        // Then
        #expect(date == nil)
    }

    // MARK: - Helpers

    // Sunday 13 December 2026, 3:30 PM, in a fixed calendar so the tests don't depend on the machine.
    private static let calendar: Calendar = {
        var calendar: Calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }()

    private static let now: Date = calendar.date(
        from: DateComponents(year: 2026, month: 12, day: 13, hour: 15, minute: 30)
    ) ?? .now

    private func makeSUT(_ phrase: String) -> Date? {
        SpokenDate.value(
            in: phrase,
            now: Self.now,
            calendar: Self.calendar
        )
    }

    private func day(_ parts: (Int, Int, Int)) -> Date? {
        Self.calendar.date(from: DateComponents(year: parts.0, month: parts.1, day: parts.2))
    }
}
