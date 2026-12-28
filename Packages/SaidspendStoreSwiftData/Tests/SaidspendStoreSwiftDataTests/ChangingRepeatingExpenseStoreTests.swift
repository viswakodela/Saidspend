import Foundation
import Testing
import SaidspendRepository
@testable import SaidspendStoreSwiftData

// Rent repeats every week and started 14 days ago, so each test starts with four expenses:
// 14 days ago, 7 days ago, today, and the one in Upcoming, 7 days from now.
@Suite("Changing repeating expenses")
struct ChangingRepeatingExpenseStoreTests {
    // MARK: - Reading

    @Test
    func repeatingExpense_hasTheSchedule() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let rent: Expense = try await expense(daysFromToday: 0, in: sut)

        // When
        let repeating: RepeatingExpense? = try await sut.repeatingExpense(id: #require(rent.repeatingExpenseID))

        // Then
        #expect(repeating?.title == "Rent")
        #expect(repeating?.schedule == RepeatSchedule(frequency: .everyWeek))
    }

    // MARK: - Deleting only the one in Upcoming

    @Test
    func delete_showsTheOneAfterIt_whenItWasInUpcoming() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)

        // When
        try await sut.delete(expense(daysFromToday: 7, in: sut).id)

        // Then
        #expect(try await daysWithRent(in: sut) == [-14, -7, 0, 14])
    }

    @Test
    func delete_addsNothing_whenItIsNotInUpcoming() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)

        // When
        try await sut.delete(expense(daysFromToday: -7, in: sut).id)

        // Then
        #expect(try await daysWithRent(in: sut) == [-14, 0, 7])
    }

    @Test
    func restore_putsUpcomingBackAsItWas() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let before: [Expense] = try await sut.allExpenses()
        let deleted: Expense = try await sut.delete(expense(daysFromToday: 7, in: sut).id)

        // When
        try await sut.restore(deleted)

        // Then
        #expect(try await sut.allExpenses() == before)
        try await sut.addDueRepeatingExpenses(asOf: date(daysFromToday: 7))
        #expect(try await daysWithRent(in: sut) == [-14, -7, 0, 7, 14])
    }

    // MARK: - Helpers

    private func saveWeeklyRent(in store: SwiftDataStore) async throws {
        let bills: ExpenseCategory = try await store.category(.billsAndUtilities)
        try await store.save(
            ExpenseDraft(
                title: "Rent",
                amount: 1200,
                date: date(daysFromToday: -14),
                categoryID: bills.id,
                repeatSchedule: RepeatSchedule(frequency: .everyWeek)
            )
        )
    }

    private func oldestFirst(in store: SwiftDataStore) async throws -> [Expense] {
        try await store.allExpenses().sorted { $0.date < $1.date }
    }

    private func expense(daysFromToday count: Int, in store: SwiftDataStore) async throws -> Expense {
        let wantedDate: Date = try date(daysFromToday: count)
        return try #require(try await store.allExpenses().first { $0.date == wantedDate })
    }

    // Each saved date as days from today, such as -7 for a week ago.
    private func daysWithRent(in store: SwiftDataStore) async throws -> [Int] {
        let today: Date = try date(daysFromToday: 0)
        return try await oldestFirst(in: store).map { expense in
            try #require(Calendar.current.dateComponents([.day], from: today, to: expense.date).day)
        }
    }

    private func date(daysFromToday count: Int) throws -> Date {
        let today: Date = Calendar.current.startOfDay(for: .now)
        return try #require(Calendar.current.date(byAdding: .day, value: count, to: today))
    }
}
