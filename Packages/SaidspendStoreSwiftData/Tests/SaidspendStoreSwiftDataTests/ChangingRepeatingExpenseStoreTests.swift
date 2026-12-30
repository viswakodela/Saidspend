import Foundation
import Testing
import SaidspendModels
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

    @Test
    func laterExpenses_hasOnlyTheOnesAfterIt_oldestFirst() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let rent: Expense = try await expense(daysFromToday: -7, in: sut)

        // When
        let later: [Expense] = try await sut.laterExpenses(than: rent.id)

        // Then
        #expect(try later.map(\.date) == [date(daysFromToday: 0), date(daysFromToday: 7)])
    }

    @Test
    func repeatingExpenses_hasTheNextOneOfEach_soonestFirst() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let gym: Expense = try await saveOnce(daysFromToday: -10, in: sut)
        try await sut.updateThisAndLater(gym.id, with: draft(changing: gym))
        try await saveOnce(daysFromToday: 1, in: sut)

        // When
        let repeating: [UpcomingRepeatingExpense] = try await sut.repeatingExpenses(asOf: .now)

        // Then
        #expect(repeating.map(\.repeatingExpense.title) == ["Gym", "Rent"])
        #expect(try repeating.map(\.nextExpense.date) == [date(daysFromToday: 4), date(daysFromToday: 7)])
        #expect(repeating.map(\.hasUsualAmount) == [true, true])
    }

    @Test
    func repeatingExpenses_hasBothAmounts_whenOnlyTheNextOneChanged() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let next: Expense = try await expense(daysFromToday: 7, in: sut)
        try await sut.update(next.id, with: draft(changing: next, amount: 1300))

        // When
        let repeating: [UpcomingRepeatingExpense] = try await sut.repeatingExpenses(asOf: .now)

        // Then
        #expect(repeating.map(\.nextExpense.amount) == [1300])
        #expect(repeating.map(\.repeatingExpense.amount) == [1200])
        #expect(repeating.map(\.hasUsualAmount) == [false])
    }

    @Test
    func repeatingExpenses_hasOnlyTheNewAmount_whenAllLaterOnesChanged() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let next: Expense = try await expense(daysFromToday: 7, in: sut)
        try await sut.updateThisAndLater(next.id, with: draft(changing: next, amount: 1300))

        // When
        let repeating: [UpcomingRepeatingExpense] = try await sut.repeatingExpenses(asOf: .now)

        // Then
        #expect(repeating.map(\.nextExpense.amount) == [1300])
        #expect(repeating.map(\.hasUsualAmount) == [true])
    }

    // The last one is today: it's listed today, and gone tomorrow.
    @Test(arguments: [(0, 1), (1, 0)])
    func repeatingExpenses_leavesOutOneThatEnded_onceItsLastDayHasPassed(
        daysFromToday: Int,
        count: Int
    ) async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let gym: Expense = try await saveOnce(daysFromToday: 0, in: sut)
        let schedule: RepeatSchedule = RepeatSchedule(frequency: .everyWeek, endDate: try date(daysFromToday: 3))
        try await sut.updateThisAndLater(gym.id, with: draft(changing: gym, schedule: schedule))

        // When
        let repeating: [UpcomingRepeatingExpense] = try await sut.repeatingExpenses(
            asOf: date(daysFromToday: daysFromToday)
        )

        // Then
        #expect(repeating.count == count)
    }

    // MARK: - Moving only the one in Upcoming

    @Test
    func update_showsTheOneAfterIt_whenUpcomingMovesToToday() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let next: Expense = try await expense(daysFromToday: 7, in: sut)

        // When
        try await sut.update(next.id, with: draft(changing: next, date: date(daysFromToday: 0)))

        // Then
        #expect(try await daysWithRent(in: sut) == [-14, -7, 0, 0, 14])
        #expect(try await sut.repeatingExpenses(asOf: .now).map(\.nextExpense.date) == [date(daysFromToday: 14)])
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

    // MARK: - Changing this and all later ones

    @Test
    func updateThisAndLater_changesLaterOnes_andLeavesEarlierOnes() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let rent: Expense = try await expense(daysFromToday: -7, in: sut)
        let groceries: ExpenseCategory = try await sut.category(.groceries)

        // When
        try await sut.updateThisAndLater(
            rent.id,
            with: draft(
                changing: rent,
                amount: 1300,
                categoryID: groceries.id
            )
        )
        try await sut.addDueRepeatingExpenses(asOf: date(daysFromToday: 7))

        // Then
        let expenses: [Expense] = try await oldestFirst(in: sut)
        #expect(try await daysWithRent(in: sut) == [-14, -7, 0, 7, 14])
        #expect(expenses.map(\.amount) == [1200, 1300, 1300, 1300, 1300])
        #expect(expenses.map(\.category.builtIn) == [.billsAndUtilities, .groceries, .groceries, .groceries, .groceries])
    }

    @Test
    func updateThisAndLater_neverBringsBackADeletedOne() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        try await sut.delete(expense(daysFromToday: 0, in: sut).id)
        let rent: Expense = try await expense(daysFromToday: -7, in: sut)

        // When
        try await sut.updateThisAndLater(rent.id, with: draft(changing: rent, amount: 1300))

        // Then
        #expect(try await daysWithRent(in: sut) == [-14, -7, 7])
    }

    @Test
    func updateThisAndLater_movesLaterOnes_whenTheDateMoves() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let rent: Expense = try await expense(daysFromToday: -7, in: sut)

        // When
        try await sut.updateThisAndLater(
            rent.id,
            with: draft(changing: rent, date: date(daysFromToday: -9))
        )
        try await sut.addDueRepeatingExpenses(asOf: date(daysFromToday: 5))

        // Then
        #expect(try await daysWithRent(in: sut) == [-14, -9, -2, 5, 12])
    }

    @Test
    func updateThisAndLater_changesHowOften_andKeepsTheDatesOfPastOnes() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let rent: Expense = try await expense(daysFromToday: -14, in: sut)

        // When
        try await sut.updateThisAndLater(
            rent.id,
            with: draft(changing: rent, schedule: RepeatSchedule(frequency: .everyTwoWeeks))
        )

        // Then
        #expect(try await daysWithRent(in: sut) == [-14, -7, 0, 14])
    }

    @Test
    func updateThisAndLater_emptiesUpcoming_whenItEndsBeforeTheNextOne() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let rent: Expense = try await expense(daysFromToday: 0, in: sut)
        let endingToday: RepeatSchedule = try RepeatSchedule(frequency: .everyWeek, endDate: date(daysFromToday: 0))

        // When
        try await sut.updateThisAndLater(rent.id, with: draft(changing: rent, schedule: endingToday))

        // Then
        #expect(try await daysWithRent(in: sut) == [-14, -7, 0])
    }

    @Test
    func updateThisAndLater_fillsUpcomingAgain_whenItNoLongerEnds() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let rent: Expense = try await expense(daysFromToday: 0, in: sut)
        let endingToday: RepeatSchedule = try RepeatSchedule(frequency: .everyWeek, endDate: date(daysFromToday: 0))
        try await sut.updateThisAndLater(rent.id, with: draft(changing: rent, schedule: endingToday))

        // When
        try await sut.updateThisAndLater(rent.id, with: draft(changing: rent))

        // Then
        #expect(try await daysWithRent(in: sut) == [-14, -7, 0, 7])
    }

    @Test
    func updateThisAndLater_stopsRepeating_whenDraftHasNoSchedule() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let rent: Expense = try await expense(daysFromToday: -7, in: sut)

        // When
        try await sut.updateThisAndLater(
            rent.id,
            with: draft(
                changing: rent,
                amount: 1300,
                schedule: nil
            )
        )

        // Then
        let expenses: [Expense] = try await oldestFirst(in: sut)
        #expect(try await daysWithRent(in: sut) == [-14, -7, 0])
        #expect(expenses.map(\.amount) == [1200, 1300, 1200])
        #expect(expenses.allSatisfy { $0.repeatingExpenseID == nil })
    }

    @Test
    func updateThisAndLater_keepsTheOneInUpcoming_whenItIsTheOneThatStops() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let rent: Expense = try await expense(daysFromToday: 7, in: sut)

        // When
        try await sut.updateThisAndLater(rent.id, with: draft(changing: rent, schedule: nil))

        // Then
        #expect(try await daysWithRent(in: sut) == [-14, -7, 0, 7])
    }

    // MARK: - Deleting this and all later ones

    @Test
    func deleteThisAndLater_keepsEarlierOnes_andStopsRepeating() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)

        // When
        try await sut.deleteThisAndLater(expense(daysFromToday: -7, in: sut).id)
        try await sut.addDueRepeatingExpenses(asOf: date(daysFromToday: 30))

        // Then
        #expect(try await daysWithRent(in: sut) == [-14])
        #expect(try await expense(daysFromToday: -14, in: sut).repeatingExpenseID == nil)
    }

    @Test
    func deleteThisAndLater_throws_whenTheExpenseDoesNotRepeat() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let coffee: Expense = try await sut.save(ExpenseDraft(title: "Coffee", amount: 4))

        // Then
        await #expect(throws: RepositoryError.notFound) {
            try await sut.deleteThisAndLater(coffee.id)
        }
    }

    @Test
    func restoreThisAndLater_putsEverythingBack_andKeepsRepeating() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let before: [Expense] = try await sut.allExpenses()
        let deleted: DeletedRepeatingExpense = try await sut.deleteThisAndLater(
            expense(daysFromToday: -7, in: sut).id
        )

        // When
        try await sut.restore(deleted)

        // Then
        #expect(try await sut.allExpenses() == before)
        try await sut.addDueRepeatingExpenses(asOf: date(daysFromToday: 7))
        #expect(try await daysWithRent(in: sut) == [-14, -7, 0, 7, 14])
    }

    @Test
    func lastDeletedExpense_hasThisAndLater_untilTheyAreRestored() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)

        // When
        let deleted: DeletedRepeatingExpense = try await sut.deleteThisAndLater(
            expense(daysFromToday: -7, in: sut).id
        )

        // Then
        #expect(await sut.lastDeletedExpense() == .thisAndLater(deleted))
        try await sut.restore(deleted)
        #expect(await sut.lastDeletedExpense() == nil)
    }

    // MARK: - Stopping

    @Test
    func stopRepeating_removesUpcoming_andKeepsTheRest() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveWeeklyRent(in: sut)
        let id: RepeatingExpense.ID = try #require(try await expense(daysFromToday: 0, in: sut).repeatingExpenseID)

        // When
        try await sut.stopRepeating(id)
        try await sut.addDueRepeatingExpenses(asOf: date(daysFromToday: 30))

        // Then
        #expect(try await daysWithRent(in: sut) == [-14, -7, 0])
        #expect(try await sut.repeatingExpense(id: id) == nil)
        #expect(try await sut.repeatingExpenses(asOf: .now).isEmpty)
    }

    // MARK: - Turning Repeat on for a saved expense

    @Test
    func updateThisAndLater_startsFromTheNextDate_whenASavedExpenseStartsRepeating() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let gym: Expense = try await saveOnce(daysFromToday: -10, in: sut)

        // When
        let updated: Expense = try await sut.updateThisAndLater(gym.id, with: draft(changing: gym))

        // Then
        #expect(updated.repeatingExpenseID != nil)
        #expect(try await daysWithRent(in: sut) == [-10, 4])
    }

    @Test
    func addDueRepeatingExpenses_neverAddsTheSkippedDates() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let gym: Expense = try await saveOnce(daysFromToday: -10, in: sut)
        try await sut.updateThisAndLater(gym.id, with: draft(changing: gym))

        // When
        try await sut.addDueRepeatingExpenses(asOf: date(daysFromToday: 5))

        // Then
        #expect(try await daysWithRent(in: sut) == [-10, 4, 11])
    }

    @Test
    func updateThisAndLater_addsNothing_whenItEndsBeforeTheNextDate() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let gym: Expense = try await saveOnce(daysFromToday: 0, in: sut)
        let schedule: RepeatSchedule = RepeatSchedule(frequency: .everyWeek, endDate: try date(daysFromToday: 3))

        // When
        try await sut.updateThisAndLater(gym.id, with: draft(changing: gym, schedule: schedule))

        // Then
        #expect(try await daysWithRent(in: sut) == [0])
    }

    // MARK: - Helpers

    @discardableResult
    private func saveOnce(daysFromToday count: Int, in store: SwiftDataStore) async throws -> Expense {
        try await store.save(
            ExpenseDraft(
                title: "Gym",
                amount: 45,
                date: date(daysFromToday: count)
            )
        )
    }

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

    private func draft(
        changing expense: Expense,
        amount: Decimal? = nil,
        date: Date? = nil,
        categoryID: ExpenseCategory.ID? = nil,
        schedule: RepeatSchedule? = RepeatSchedule(frequency: .everyWeek)
    ) -> ExpenseDraft {
        var draft: ExpenseDraft = ExpenseDraft(editing: expense)
        draft.amount = amount ?? expense.amount
        draft.date = date ?? expense.date
        draft.categoryID = categoryID ?? expense.category.id
        draft.repeatSchedule = schedule
        return draft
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
