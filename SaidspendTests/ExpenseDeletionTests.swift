import Foundation
import SaidspendRepository
import Testing
@testable import Saidspend

@MainActor
@Suite("Expense deletion", .tags(.home, .allExpenses))
struct ExpenseDeletionTests {
    // MARK: - Deleting

    @Test
    func onUserDidTapDelete_deletesTheExpenseAndOffersUndo() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, in: repositories)
        let sut: ExpenseDeletion = makeSUT(repositories: repositories)

        // When
        await sut.onUserDidTapDelete(coffee)

        // Then
        #expect(sut.deletedExpense == coffee)
        #expect(try await repositories.expenses.allExpenses().isEmpty)
    }

    @Test
    func onUserDidTapDelete_offersUndoForTheLatest_whenAnotherWasJustDeleted() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, in: repositories)
        let taxi: Expense = try await save(18, in: repositories)
        let sut: ExpenseDeletion = makeSUT(repositories: repositories)
        await sut.onUserDidTapDelete(coffee)

        // When
        await sut.onUserDidTapDelete(taxi)

        // Then
        #expect(sut.deletedExpense == taxi)
        #expect(try await repositories.expenses.allExpenses().isEmpty)
    }

    @Test
    func onUserDidTapDelete_keepsTheExpenseAndShowsAnError_whenDeletingFails() async throws {
        // Given
        let repositories: Repositories = try await makeFailingRepositories(failsToDelete: true)
        let coffee: Expense = try await save(5, in: repositories)
        let sut: ExpenseDeletion = makeSUT(repositories: repositories)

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
        let sut: ExpenseDeletion = makeSUT(repositories: repositories)
        await sut.onUserDidTapDelete(coffee)

        // When
        await sut.onUserDidUndoDelete(coffee)

        // Then
        #expect(sut.deletedExpense == nil)
        #expect(try await repositories.expenses.allExpenses() == [coffee])
    }

    @Test
    func onUserDidUndoDelete_keepsTheExpenseForTryingAgain_whenRestoringFails() async throws {
        // Given
        let repositories: Repositories = try await makeFailingRepositories(failsToRestore: true)
        let coffee: Expense = try await save(5, in: repositories)
        let sut: ExpenseDeletion = makeSUT(repositories: repositories)
        await sut.onUserDidTapDelete(coffee)

        // When
        await sut.onUserDidUndoDelete(coffee)

        // Then
        #expect(sut.isShowingUndoError)
        #expect(sut.expenseNotRestored == coffee)
    }

    // MARK: - Helpers

    private func makeSUT(repositories: Repositories) -> ExpenseDeletion {
        ExpenseDeletion(expenses: repositories.expenses)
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
}
