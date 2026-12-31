import Foundation
import SaidspendRepository
import SaidspendShared
import SaidspendTestSupport
import Testing
@testable import Saidspend

@MainActor
@Suite("Repeating expense change", .tags(.allExpenses))
struct RepeatingExpenseChangeTests {
    @Test
    func message_saysHowOftenItRepeats_whenThereAreNoLaterOnes() throws {
        // Given
        let sut: RepeatingExpenseChange = try makeSUT(date: day(2026, 12, 28))

        // Then
        #expect(sut.message == "Phone bill repeats every month.")
    }

    @Test
    func message_listsTheLaterOnes_andSaysWhichIsUpcoming() throws {
        // Given
        let sut: RepeatingExpenseChange = try makeSUT(
            date: day(2026, 9, 28),
            laterDates: [day(2026, 10, 28), day(2026, 11, 28), day(2026, 12, 28)]
        )

        // Then
        #expect(sut.message.hasPrefix("“This and all later ones” also changes Oct 28, Nov 28"))
        #expect(sut.message.hasSuffix("and the upcoming Dec 28."))
    }

    @Test
    func message_countsTheLaterOnes_whenThereAreManyMore() throws {
        // Given
        let sut: RepeatingExpenseChange = try makeSUT(
            date: day(2026, 8, 28),
            laterDates: [day(2026, 9, 28), day(2026, 10, 28), day(2026, 11, 28), day(2026, 12, 28)]
        )

        // Then
        #expect(
            sut.message
                == "“This and all later ones” also changes 4 more, from Sep 28 to the upcoming Dec 28."
        )
    }

    @Test
    func message_saysWhereTheLaterOnesMove_whenTheDateMoved() throws {
        // Given
        let sut: RepeatingExpenseChange = try makeSUT(
            date: day(2026, 11, 28),
            newDate: day(2026, 11, 25),
            laterDates: [day(2026, 12, 28)]
        )

        // Then
        #expect(
            sut.message
                == "You moved this one from Nov 28 to Nov 25. All later ones move to the 25th too, starting with Dec 25."
        )
    }

    @Test
    func message_leavesOutTheDayOfTheMonth_whenItRepeatsEveryWeek() throws {
        // Given
        let sut: RepeatingExpenseChange = try makeSUT(
            date: day(2026, 11, 28),
            newDate: day(2026, 11, 25),
            schedule: RepeatSchedule(frequency: .everyWeek)
        )

        // Then
        #expect(
            sut.message
                == "You moved this one from Nov 28 to Nov 25. All later ones move too, starting with Dec 2."
        )
    }

    @Test
    func message_doesNotMentionMoving_whenItEndsBeforeTheNextOne() throws {
        // Given
        let sut: RepeatingExpenseChange = try makeSUT(
            date: day(2026, 11, 28),
            newDate: day(2026, 11, 25),
            schedule: RepeatSchedule(frequency: .everyMonth, endDate: day(2026, 12, 1))
        )

        // Then
        #expect(sut.message == "Phone bill repeats every month.")
    }

    // MARK: - Helpers

    // A phone bill, seen on November 30, 2026.
    private func makeSUT(
        date: Date,
        newDate: Date? = nil,
        laterDates: [Date] = [],
        schedule: RepeatSchedule = RepeatSchedule(frequency: .everyMonth)
    ) throws -> RepeatingExpenseChange {
        let expense: Expense = makeExpense(on: date)
        return RepeatingExpenseChange(
            expense: expense,
            newDate: newDate ?? date,
            repeatingExpense: RepeatingExpense(
                id: UUID(),
                title: expense.title,
                amount: expense.amount,
                currencyCode: expense.currencyCode,
                place: "",
                notes: "",
                category: expense.category,
                schedule: schedule,
                firstDate: date,
                addedCount: laterDates.count + 1,
                createdAt: date
            ),
            laterExpenses: laterDates.map { makeExpense(on: $0) },
            dateRanges: DateRanges(now: try day(2026, 11, 30), calendar: testCalendar)
        )
    }

    private func makeExpense(on date: Date) -> Expense {
        Expense(
            title: "Phone bill",
            amount: 45,
            currencyCode: "USD",
            date: date,
            category: ExpenseCategory(
                name: "Bills & Utilities",
                symbolName: "bolt",
                sortOrder: 0
            )
        )
    }
}
