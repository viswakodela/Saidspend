import Foundation
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import Testing
@testable import Saidspend

@MainActor
@Suite("Expense detail loading view model", .tags(.allExpenses))
struct ExpenseDetailLoadingViewModelTests {
    @Test
    func onViewAppear_loadsTheExpenseWithThatID() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save("Taxi", in: repositories)
        let dinner: Expense = try await save("Dinner", in: repositories)
        let sut: ExpenseDetailLoadingViewModel = makeSUT(expenseID: dinner.id, repositories: repositories)

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.detail?.expense == dinner)
        #expect(!sut.shouldDismiss)
    }

    @Test
    func onViewAppear_goesBack_whenTheExpenseNoLongerExists() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let dinner: Expense = try await save("Dinner", in: repositories)
        _ = try await repositories.expenses.delete(dinner.id)
        let sut: ExpenseDetailLoadingViewModel = makeSUT(expenseID: dinner.id, repositories: repositories)

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.detail == nil)
        #expect(sut.shouldDismiss)
    }

    @Test
    func onViewAppear_goesBack_whenLoadingFails() async throws {
        // Given
        let store: Repositories = try await Repositories.inMemory()
        let dinner: Expense = try await save("Dinner", in: store)
        let repositories: Repositories = Repositories(
            expenses: FailingExpenseRepository(store: store.expenses, failsToLoadExpense: true),
            categories: store.categories,
            changes: store.changes
        )
        let sut: ExpenseDetailLoadingViewModel = makeSUT(expenseID: dinner.id, repositories: repositories)

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.detail == nil)
        #expect(sut.shouldDismiss)
    }

    @Test
    func onViewAppear_keepsTheExpenseItOpenedWith_whenCalledAgain() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let dinner: Expense = try await save("Dinner", in: repositories)
        let sut: ExpenseDetailLoadingViewModel = makeSUT(expenseID: dinner.id, repositories: repositories)
        await sut.onViewAppear()
        _ = try await repositories.expenses.delete(dinner.id)

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.detail?.expense == dinner)
        #expect(!sut.shouldDismiss)
    }

    // MARK: - Helpers

    private func makeSUT(
        expenseID: Expense.ID,
        repositories: Repositories
    ) -> ExpenseDetailLoadingViewModel {
        ExpenseDetailLoadingViewModel(
            expenseID: expenseID,
            repositories: repositories,
            deletion: ExpenseDeletionState(expenses: repositories.expenses)
        )
    }

    @discardableResult
    private func save(
        _ title: String,
        in repositories: Repositories
    ) async throws -> Expense {
        let draft: ExpenseDraft = ExpenseDraft(
            title: title,
            amount: 42.5,
            currencyCode: "USD",
            date: .now
        )
        return try await repositories.expenses.save(draft)
    }
}
