import Foundation
import SaidspendRepository
import SaidspendTestSupport
import Testing
@testable import SaidspendShared

@Suite("Expense draft repeat", .tags(.addExpense))
struct ExpenseDraftRepeatTests {
    // MARK: - Repeat and Ends

    @Test
    func repeatFrequency_keepsTheEndDate_whenItChanges() throws {
        // Given
        let endDate: Date = try day(2027, 3, 28)
        var sut: ExpenseDraft = try makeSUT(schedule: RepeatSchedule(frequency: .everyMonth, endDate: endDate))

        // When
        sut.repeatFrequency = .everyWeek

        // Then
        #expect(sut.repeatSchedule == RepeatSchedule(frequency: .everyWeek, endDate: endDate))
    }

    @Test
    func repeatFrequency_removesTheSchedule_whenNever() throws {
        // Given
        var sut: ExpenseDraft = try makeSUT(schedule: RepeatSchedule(frequency: .everyMonth))

        // When
        sut.repeatFrequency = nil

        // Then
        #expect(sut.repeatSchedule == nil)
        #expect(!sut.hasEndDate)
    }

    @Test
    func hasEndDate_startsAYearAfterTheExpense() throws {
        // Given
        var sut: ExpenseDraft = try makeSUT(schedule: RepeatSchedule(frequency: .everyMonth))

        // When
        sut.hasEndDate = true

        // Then
        #expect(sut.endDate == Calendar.current.date(byAdding: .year, value: 1, to: sut.date))
    }

    @Test
    func keepEndDateAfterDate_movesTheEnd_whenTheDatePassesIt() throws {
        // Given
        var sut: ExpenseDraft = try makeSUT(
            schedule: RepeatSchedule(frequency: .everyMonth, endDate: day(2026, 12, 28))
        )
        sut.date = try day(2027, 1, 5)

        // When
        sut.keepEndDateAfterDate()

        // Then
        #expect(sut.endDate == sut.date)
    }

    // MARK: - Next date

    // Bought on September 15, seen on November 28: Oct 15 and Nov 15 are skipped.
    @Test
    func nextDateAfterSkipping_isTheFirstOneAfterToday() throws {
        // Given
        let sut: ExpenseDraft = try makeSUT(schedule: RepeatSchedule(frequency: .everyMonth))

        // When
        let nextDate: Date? = try sut.nextDateAfterSkipping(now: day(2026, 11, 28), calendar: testCalendar)

        // Then
        #expect(try nextDate == day(2026, 12, 15, hour: 0))
    }

    @Test
    func nextDateAfterSkipping_isNil_whenNothingIsSkipped() throws {
        // Given
        let sut: ExpenseDraft = try makeSUT(schedule: RepeatSchedule(frequency: .everyMonth))

        // When
        let nextDate: Date? = try sut.nextDateAfterSkipping(now: day(2026, 9, 20), calendar: testCalendar)

        // Then
        #expect(nextDate == nil)
    }

    @Test
    func nextDateAfterSkipping_isNil_whenItEndsBeforeThen() throws {
        // Given
        let sut: ExpenseDraft = try makeSUT(
            schedule: RepeatSchedule(frequency: .everyMonth, endDate: day(2026, 12, 1))
        )

        // When
        let nextDate: Date? = try sut.nextDateAfterSkipping(now: day(2026, 11, 28), calendar: testCalendar)

        // Then
        #expect(nextDate == nil)
    }

    // MARK: - Helpers

    private func makeSUT(schedule: RepeatSchedule) throws -> ExpenseDraft {
        ExpenseDraft(
            title: "Gym",
            amount: 45,
            date: try day(2026, 9, 15),
            repeatSchedule: schedule
        )
    }
}
