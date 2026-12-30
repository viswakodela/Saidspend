import Foundation
import Testing
import SaidspendModels
import SaidspendRepository
@testable import SaidspendStoreSwiftData

// Saving a repeating expense also adds the ones due by the real today. These
// tests use dates in 2095, so nothing is due until they say so.
@Suite("Repeating expenses")
struct RepeatingExpenseStoreTests {
    // MARK: - Saving

    @Test
    func save_addsOnlyTheFirstOne_whenItIsInTheFuture() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When
        let first: Expense = try await saveRent(on: day(2095, 1, 5), in: sut)

        // Then
        #expect(try await sut.allExpenses() == [first])
        #expect(first.repeatingExpenseID != nil)
    }

    @Test
    func save_addsTheMissedOnesAndTheNextOne_whenItStartedInThePast() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let twoWeeksAgo: Date = try daysFromToday(-14)

        // When
        try await saveRent(
            on: twoWeeksAgo,
            frequency: .everyWeek,
            in: sut
        )

        // Then
        #expect(try await savedDates(in: sut) == [
            twoWeeksAgo,
            daysFromToday(-7),
            daysFromToday(0),
            daysFromToday(7),
        ])
    }

    @Test
    func save_doesNotRepeat_whenDraftHasNoSchedule() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When
        let saved: Expense = try await sut.save(
            ExpenseDraft(
                title: "Coffee",
                amount: 4,
                date: day(2095, 1, 5)
            )
        )
        try await sut.addDueRepeatingExpenses(asOf: day(2095, 12, 31))

        // Then
        #expect(try await sut.allExpenses() == [saved])
        #expect(saved.repeatingExpenseID == nil)
    }

    // MARK: - Adding the due ones

    @Test
    func addDue_addsTheNextOne_onTheDayItself() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveRent(on: day(2095, 1, 5), in: sut)

        // When
        try await sut.addDueRepeatingExpenses(asOf: day(2095, 1, 5))

        // Then
        #expect(try await savedDates(in: sut) == startsOfDays([(1, 5), (2, 5)]))
    }

    @Test
    func addDue_addsEveryMissedOneAndOnlyOneUpcoming() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveRent(on: day(2095, 1, 5), in: sut)

        // When
        try await sut.addDueRepeatingExpenses(asOf: day(2095, 4, 20))

        // Then
        #expect(try await savedDates(in: sut) == startsOfDays([(1, 5), (2, 5), (3, 5), (4, 5), (5, 5)]))
    }

    @Test
    func addDue_addsNothing_whenRunAgainOnTheSameDay() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveRent(on: day(2095, 1, 5), in: sut)
        try await sut.addDueRepeatingExpenses(asOf: day(2095, 1, 5))
        let before: [Expense] = try await sut.allExpenses()

        // When
        try await sut.addDueRepeatingExpenses(asOf: day(2095, 1, 5))

        // Then
        #expect(try await sut.allExpenses() == before)
    }

    @Test
    func addDue_copiesTheExpense() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let first: Expense = try await saveRent(on: day(2095, 1, 5), in: sut)

        // When
        try await sut.addDueRepeatingExpenses(asOf: day(2095, 1, 5))

        // Then
        let next: Expense = try #require(try await sut.allExpenses().first)
        #expect(next.id != first.id)
        #expect(next.title == "Rent")
        #expect(next.amount == 1200)
        #expect(next.currencyCode == "CAD")
        #expect(next.place == "Maple Homes")
        #expect(next.notes == "Unit 4")
        #expect(next.category == first.category)
        #expect(next.repeatingExpenseID == first.repeatingExpenseID)
    }

    @Test
    func addDue_sendsOneChange() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveRent(on: day(2095, 1, 5), in: sut)
        var changes: AsyncStream<Set<StoreChange>>.Iterator = await sut.changes().makeAsyncIterator()

        // When
        try await sut.addDueRepeatingExpenses(asOf: day(2095, 1, 5))

        // Then
        #expect(await changes.next() == [.expenses, .repeatingExpenses])
    }

    // MARK: - Dates

    @Test
    func addDue_usesTheLastDayOfAShorterMonth_thenReturnsToThe31st() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveRent(on: day(2095, 1, 31), in: sut)

        // When
        try await sut.addDueRepeatingExpenses(asOf: day(2095, 2, 28))

        // Then
        #expect(try await savedDates(in: sut) == startsOfDays([(1, 31), (2, 28), (3, 31)]))
    }

    @Test
    func addDue_stopsAfterTheEndDate_andIncludesTheEndDateItself() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveRent(
            on: day(2095, 1, 5),
            endDate: day(2095, 3, 5),
            in: sut
        )

        // When
        try await sut.addDueRepeatingExpenses(asOf: day(2095, 12, 31))

        // Then
        #expect(try await savedDates(in: sut) == startsOfDays([(1, 5), (2, 5), (3, 5)]))
    }

    // MARK: - Deleting and undo

    @Test
    func addDue_neverBringsBackADeletedOne() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveRent(on: day(2095, 1, 5), in: sut)
        try await sut.addDueRepeatingExpenses(asOf: day(2095, 1, 5))
        let february: Expense = try #require(try await sut.allExpenses().first)
        try await sut.delete(february.id)

        // When
        try await sut.addDueRepeatingExpenses(asOf: day(2095, 2, 5))

        // Then
        #expect(try await savedDates(in: sut) == startsOfDays([(1, 5), (3, 5)]))
    }

    @Test
    func restore_putsARepeatingExpenseBackExactlyAsItWas() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let first: Expense = try await saveRent(on: day(2095, 1, 5), in: sut)
        let deleted: Expense = try await sut.delete(first.id)

        // When
        try await sut.restore(deleted)

        // Then
        #expect(try await sut.expense(id: first.id) == first)
    }

    @Test
    func deleteAll_stopsRepeatingExpenses() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveRent(on: day(2095, 1, 5), in: sut)
        try await sut.deleteAll()

        // When
        try await sut.addDueRepeatingExpenses(asOf: day(2095, 12, 31))

        // Then
        #expect(try await sut.allExpenses().isEmpty)
    }

    // MARK: - Categories

    @Test
    func deleteCategory_movesLaterOnesToOther() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let home: ExpenseCategory = try await sut.createCategory(name: "Home", symbolName: "house")
        try await saveRent(
            on: day(2095, 1, 5),
            categoryID: home.id,
            in: sut
        )
        try await sut.deleteCategory(home.id)

        // When
        try await sut.addDueRepeatingExpenses(asOf: day(2095, 1, 5))

        // Then
        #expect(try await sut.allExpenses().map(\.category.builtIn) == [.other, .other])
    }

    // MARK: - Helpers

    @discardableResult
    private func saveRent(
        on date: Date,
        frequency: RepeatFrequency = .everyMonth,
        endDate: Date? = nil,
        categoryID: ExpenseCategory.ID? = nil,
        in store: SwiftDataStore
    ) async throws -> Expense {
        let bills: ExpenseCategory = try await store.category(.billsAndUtilities)
        return try await store.save(
            ExpenseDraft(
                title: "Rent",
                amount: 1200,
                currencyCode: "CAD",
                place: "Maple Homes",
                date: date,
                notes: "Unit 4",
                categoryID: categoryID ?? bills.id,
                repeatSchedule: RepeatSchedule(frequency: frequency, endDate: endDate)
            )
        )
    }

    private func savedDates(in store: SwiftDataStore) async throws -> [Date] {
        try await store.allExpenses().map(\.date).sorted()
    }

    // Month and day pairs in 2095, such as (2, 28) for Feb 28, 2095.
    private func startsOfDays(_ monthsAndDays: [(Int, Int)]) throws -> [Date] {
        try monthsAndDays.map { Calendar.current.startOfDay(for: try day(2095, $0.0, $0.1)) }
    }

    private func daysFromToday(_ count: Int) throws -> Date {
        let today: Date = Calendar.current.startOfDay(for: .now)
        return try #require(Calendar.current.date(byAdding: .day, value: count, to: today))
    }
}
