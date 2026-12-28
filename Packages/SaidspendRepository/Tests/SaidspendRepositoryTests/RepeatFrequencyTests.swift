import Foundation
import Testing
import SaidspendRepository

@Suite("Repeat frequency")
struct RepeatFrequencyTests {
    @Test(arguments: [
        (RepeatFrequency.everyWeek, ["2027-01-31", "2027-02-07", "2027-02-14"]),
        (RepeatFrequency.everyTwoWeeks, ["2027-01-31", "2027-02-14", "2027-02-28"]),
        (RepeatFrequency.everyMonth, ["2027-01-31", "2027-02-28", "2027-03-31"]),
        (RepeatFrequency.everyThreeMonths, ["2027-01-31", "2027-04-30", "2027-07-31"]),
        (RepeatFrequency.everyYear, ["2027-01-31", "2028-01-31", "2029-01-31"]),
    ])
    func date_repeatsAsOftenAsChosen(frequency: RepeatFrequency, expected: [String]) throws {
        // When
        let dates: [String] = try makeSUT(
            frequency: frequency,
            startingOn: "2027-01-31",
            count: 3
        )

        // Then
        #expect(dates == expected)
    }

    @Test
    func date_isFeb29InALeapYear_whenItStartsOnThe31st() throws {
        // When
        let dates: [String] = try makeSUT(
            frequency: .everyMonth,
            startingOn: "2028-01-31",
            count: 3
        )

        // Then
        #expect(dates == ["2028-01-31", "2028-02-29", "2028-03-31"])
    }

    @Test
    func date_returnsToFeb29_inTheNextLeapYear() throws {
        // When
        let dates: [String] = try makeSUT(
            frequency: .everyYear,
            startingOn: "2028-02-29",
            count: 5
        )

        // Then
        #expect(dates == ["2028-02-29", "2029-02-28", "2030-02-28", "2031-02-28", "2032-02-29"])
    }

    // MARK: - Helpers

    // The first `count` dates, written like "2027-01-31".
    private func makeSUT(
        frequency: RepeatFrequency,
        startingOn firstDay: String,
        count: Int
    ) throws -> [String] {
        let timeZone: TimeZone = try #require(TimeZone(identifier: "America/Toronto"))
        var calendar: Calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let style: Date.ISO8601FormatStyle = Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day()
        let firstDate: Date = try style.parse(firstDay)
        return try (0..<count).map { index in
            let date: Date = try #require(
                frequency.date(
                    startingOn: firstDate,
                    afterRepeating: index,
                    calendar: calendar
                )
            )
            return date.formatted(style)
        }
    }
}
