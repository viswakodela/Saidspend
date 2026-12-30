import Foundation
import SaidspendModels
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SaidspendTestSupport
import Testing
@testable import Saidspend

@MainActor
@Suite("Expense deletion state", .tags(.home, .allExpenses))
struct ExpenseDeletionStateTests {
    // MARK: - Deleting

    @Test
    func onUserDidTapDelete_deletesTheExpenseAndOffersUndo() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)

        // When
        await sut.onUserDidTapDelete(coffee)

        // Then
        #expect(sut.deletedExpense == .one(coffee))
        #expect(try await repositories.expenses.allExpenses().isEmpty)
    }

    @Test
    func onUserDidTapDelete_offersUndoForTheLatest_whenAnotherWasJustDeleted() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, in: repositories)
        let taxi: Expense = try await save(18, in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)
        await sut.onUserDidTapDelete(coffee)

        // When
        await sut.onUserDidTapDelete(taxi)

        // Then
        #expect(sut.deletedExpense == .one(taxi))
        #expect(try await repositories.expenses.allExpenses().isEmpty)
    }

    @Test
    func onUserDidTapDelete_keepsTheExpenseAndShowsAnError_whenDeletingFails() async throws {
        // Given
        let repositories: Repositories = try await makeFailingRepositories(failsToDelete: true)
        let coffee: Expense = try await save(5, in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)

        // When
        await sut.onUserDidTapDelete(coffee)

        // Then
        #expect(sut.isShowingDeleteError)
        #expect(sut.deletedExpense == nil)
        #expect(try await repositories.expenses.allExpenses() == [coffee])
    }

    // MARK: - Undo

    @Test
    func onUserDidUndoDelete_putsTheExpenseBackAndHidesTheMessage() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)
        await sut.onUserDidTapDelete(coffee)

        // When
        await sut.onUserDidUndoDelete(.one(coffee))

        // Then
        #expect(sut.deletedExpense == nil)
        #expect(try await repositories.expenses.allExpenses() == [coffee])
    }

    @Test
    func onUserDidUndoDelete_keepsTheExpenseForTryingAgain_whenRestoringFails() async throws {
        // Given
        let repositories: Repositories = try await makeFailingRepositories(failsToRestore: true)
        let coffee: Expense = try await save(5, in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)
        await sut.onUserDidTapDelete(coffee)

        // When
        await sut.onUserDidUndoDelete(.one(coffee))

        // Then
        #expect(sut.isShowingUndoError)
        #expect(sut.expenseNotRestored == .one(coffee))
    }

    // MARK: - Back from the expense a row opened

    @Test
    func onListAppear_offersUndo_afterTheOpenedExpenseIsDeleted() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)
        sut.onUserDidLeaveList(for: coffee)
        try await repositories.expenses.delete(coffee.id)

        // When
        await sut.onListAppear()

        // Then
        #expect(sut.deletedExpense == .one(coffee))
    }

    @Test
    func onListAppear_offersUndo_afterTheOpenedExpenseAndAllLaterOnesAreDeleted() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)
        sut.onUserDidLeaveList(for: rent[1])
        let deleted: DeletedRepeatingExpense = try await repositories.expenses.deleteThisAndLater(rent[1].id)

        // When
        await sut.onListAppear()

        // Then
        #expect(sut.deletedExpense == .thisAndLater(deleted))
    }

    @Test
    func onListAppear_offersNothing_whenAnotherExpenseWasDeleted() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, in: repositories)
        let taxi: Expense = try await save(18, in: repositories)
        try await repositories.expenses.delete(taxi.id)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)
        sut.onUserDidLeaveList(for: coffee)

        // When
        await sut.onListAppear()

        // Then
        #expect(sut.deletedExpense == nil)
    }

    @Test
    func onListAppear_offersUndoOnlyOnce() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)
        sut.onUserDidLeaveList(for: coffee)
        try await repositories.expenses.delete(coffee.id)
        await sut.onListAppear()
        sut.deletedExpense = nil

        // When
        await sut.onListAppear()

        // Then
        #expect(sut.deletedExpense == nil)
    }

    // The list appears during the swipe, before the expense is deleted.
    @Test
    func onListAppear_offersUndo_whenASwipeBackWasCancelledFirst() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)
        sut.onUserDidLeaveList(for: coffee)
        await sut.onListAppear()
        try await repositories.expenses.delete(coffee.id)

        // When
        await sut.onListAppear()

        // Then
        #expect(sut.deletedExpense == .one(coffee))
    }

    @Test
    func onListAppear_offersNothing_whenAnotherListDeletedTheExpenseLater() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)
        sut.onUserDidLeaveList(for: coffee)
        await sut.onListAppear()
        sut.onUserDidLeaveList(for: nil)
        try await repositories.expenses.delete(coffee.id)

        // When
        await sut.onListAppear()

        // Then
        #expect(sut.deletedExpense == nil)
    }

    @Test
    func onListAppear_offersNothingAgain_whenTheListItselfDeletedTheExpense() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)
        sut.onUserDidLeaveList(for: coffee)
        await sut.onListAppear()
        await sut.onUserDidTapDelete(coffee)
        sut.deletedExpense = nil

        // When
        await sut.onListAppear()

        // Then
        #expect(sut.deletedExpense == nil)
    }

    @Test
    func onUserDidLeaveList_hidesTheMessage() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, in: repositories)
        let taxi: Expense = try await save(18, in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)
        await sut.onUserDidTapDelete(coffee)

        // When
        sut.onUserDidLeaveList(for: taxi)

        // Then
        #expect(sut.deletedExpense == nil)
    }

    // MARK: - Repeating expenses

    @Test
    func onUserDidTapDelete_asksWhichOnes_whenTheExpenseRepeats() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)

        // When
        await sut.onUserDidTapDelete(rent[1])

        // Then
        #expect(sut.isAskingWhichToDelete)
        #expect(sut.expenseToDelete == rent[1])
        #expect(sut.repeatsMessage == "Rent repeats every week.")
        #expect(sut.deletedExpense == nil)
        #expect(try await repositories.expenses.allExpenses().count == 4)
    }

    @Test
    func onUserDidDeleteOnlyThisOne_keepsTheOthers() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)

        // When
        await sut.onUserDidDeleteOnlyThisOne(rent[1])

        // Then
        let left: [Expense] = try await repositories.expenses.allExpenses()
        #expect(Set(left.map(\.id)) == [rent[0].id, rent[2].id, rent[3].id])
    }

    @Test
    func onUserDidDeleteThisAndLater_keepsOnlyTheEarlierOnes() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)

        // When
        await sut.onUserDidDeleteThisAndLater(rent[1])

        // Then
        #expect(try await repositories.expenses.allExpenses().map(\.id) == [rent[0].id])
    }

    @Test
    func onUserDidUndoDelete_putsAllLaterOnesBack() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDeletionState = makeSUT(repositories: repositories)
        await sut.onUserDidDeleteThisAndLater(rent[1])
        let deleted: DeletedExpense = try #require(sut.deletedExpense)

        // When
        await sut.onUserDidUndoDelete(deleted)

        // Then
        #expect(sut.deletedExpense == nil)
        #expect(try await Set(repositories.expenses.allExpenses()) == Set(rent))
    }

    // MARK: - Helpers

    private func makeSUT(repositories: Repositories) -> ExpenseDeletionState {
        ExpenseDeletionState(expenses: repositories.expenses)
    }

    // The real store in memory, except that deleting or restoring throws.
    private func makeFailingRepositories(
        failsToDelete: Bool = false,
        failsToRestore: Bool = false
    ) async throws -> Repositories {
        let repositories: Repositories = try await Repositories.inMemory()
        return Repositories(
            expenses: FailingExpenseRepository(
                store: repositories.expenses,
                failsToDelete: failsToDelete,
                failsToRestore: failsToRestore
            ),
            categories: repositories.categories,
            changes: repositories.changes
        )
    }

    private func save(
        _ amount: Decimal,
        in repositories: Repositories
    ) async throws -> Expense {
        let draft: ExpenseDraft = ExpenseDraft(
            title: "Test",
            amount: amount,
            currencyCode: "USD",
            date: .now
        )
        return try await repositories.expenses.save(draft)
    }

    // Rent that started 14 days ago and repeats every week, so there are 4: 14 and 7 days ago,
    // today, and the next one in 7 days. Returns them oldest first.
    private func saveWeeklyRent(in repositories: Repositories) async throws -> [Expense] {
        let start: Date = try #require(Calendar.current.date(byAdding: .day, value: -14, to: .now))
        let draft: ExpenseDraft = ExpenseDraft(
            title: "Rent",
            amount: 1200,
            currencyCode: "USD",
            date: start,
            repeatSchedule: RepeatSchedule(frequency: .everyWeek)
        )
        try await repositories.expenses.save(draft)
        return try await repositories.expenses.allExpenses().sorted { $0.date < $1.date }
    }
}
