import Foundation
import SaidspendRepository
import Testing
@testable import Saidspend

@MainActor
@Suite("Expense detail view model", .tags(.allExpenses))
struct ExpenseDetailViewModelTests {
    private let separator: String = Locale.current.decimalSeparator ?? "."

    // MARK: - Opening

    @Test
    func init_fillsTheFieldsFromTheExpense() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let expense: Expense = try await saveDinner(in: repositories)

        // When
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: expense)

        // Then
        #expect(sut.draft == ExpenseDraft(editing: expense))
        #expect(sut.amountText == "1042" + separator + "50")
    }

    @Test
    func hasChanges_isFalse_whenOpened() async throws {
        // Given
        let sut: ExpenseDetailViewModel = try await makeSUT()

        // When
        await sut.onViewAppear()

        // Then
        #expect(!sut.hasChanges)
        #expect(!sut.categories.isEmpty)
    }

    // MARK: - Changing fields

    @Test
    func hasChanges_isTrue_whenAFieldChanges() async throws {
        // Given
        let sut: ExpenseDetailViewModel = try await makeSUT()

        // When
        sut.draft.notes = "Birthday"

        // Then
        #expect(sut.hasChanges)
    }

    @Test
    func hasChanges_isFalse_whenTheAmountIsTypedBack() async throws {
        // Given
        let sut: ExpenseDetailViewModel = try await makeSUT()
        sut.amountText = "9"

        // When
        sut.amountText = "1042" + separator + "5"

        // Then
        #expect(!sut.hasChanges)
    }

    @Test
    func category_followsThePickedOne() async throws {
        // Given
        let sut: ExpenseDetailViewModel = try await makeSUT()
        await sut.onViewAppear()
        let travel: ExpenseCategory = try #require(sut.categories.first { $0.builtIn == .travel })

        // When
        sut.draft.categoryID = travel.id

        // Then
        #expect(sut.category == travel)
    }

    @Test
    func canSave_isFalse_whenTheAmountIsCleared() async throws {
        // Given
        let sut: ExpenseDetailViewModel = try await makeSUT()

        // When
        sut.amountText = ""

        // Then
        #expect(!sut.canSave)
    }

    // MARK: - Going back

    @Test
    func onUserDidTapBack_asksBeforeDiscarding() async throws {
        // Given
        let sut: ExpenseDetailViewModel = try await makeSUT()
        sut.draft.title = "Lunch"

        // When
        sut.onUserDidTapBack()

        // Then
        #expect(sut.isConfirmingDiscard)
    }

    // MARK: - Saving

    @Test
    func onUserDidTapSave_storesTheChanges() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let expense: Expense = try await saveDinner(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: expense)
        sut.draft.title = "Lunch"
        sut.amountText = "18" + separator + "75"

        // When
        let isSaved: Bool = await sut.onUserDidTapSave()

        // Then
        let stored: Expense = try #require(try await repositories.expenses.expense(id: expense.id))
        #expect(isSaved)
        #expect(stored.title == "Lunch")
        #expect(stored.amount == Decimal(string: "18.75"))
        #expect(stored.spokenText == expense.spokenText)
        #expect(stored.updatedAt != nil)
    }

    @Test
    func onUserDidTapSave_writesNothing_whenNothingChanged() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let expense: Expense = try await saveDinner(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: expense)

        // When
        let isDone: Bool = await sut.onUserDidTapSave()

        // Then
        let stored: Expense = try #require(try await repositories.expenses.expense(id: expense.id))
        #expect(isDone)
        #expect(stored.updatedAt == nil)
    }

    @Test
    func onUserDidTapSave_keepsTheChangesAndShowsAnError_whenSavingFails() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let expense: Expense = try await saveDinner(in: repositories)
        let failingRepositories: Repositories = Repositories(
            expenses: FailingExpenseRepository(store: repositories.expenses, failsToUpdate: true),
            categories: repositories.categories,
            changes: repositories.changes
        )
        let sut: ExpenseDetailViewModel = makeSUT(repositories: failingRepositories, expense: expense)
        sut.draft.title = "Lunch"

        // When
        let isSaved: Bool = await sut.onUserDidTapSave()

        // Then
        #expect(!isSaved)
        #expect(sut.isShowingSaveError)
        #expect(sut.draft.title == "Lunch")
        #expect(sut.canSave)
    }

    // MARK: - Deleting

    @Test
    func onUserDidTapDelete_deletesTheExpenseAndOffersUndoOnTheList() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let expense: Expense = try await saveDinner(in: repositories)
        let deletion: ExpenseDeletion = ExpenseDeletion(expenses: repositories.expenses)
        let sut: ExpenseDetailViewModel = makeSUT(
            repositories: repositories,
            expense: expense,
            deletion: deletion
        )

        // When
        await sut.onUserDidTapDelete()

        // Then
        #expect(deletion.deletedExpense == expense)
        #expect(try await repositories.expenses.allExpenses().isEmpty)
    }

    @Test
    func onUserDidTapDelete_dropsUnsavedChanges_soUndoRestoresTheSavedExpense() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let expense: Expense = try await saveDinner(in: repositories)
        let deletion: ExpenseDeletion = ExpenseDeletion(expenses: repositories.expenses)
        let sut: ExpenseDetailViewModel = makeSUT(
            repositories: repositories,
            expense: expense,
            deletion: deletion
        )
        sut.draft.title = "Lunch"
        await sut.onUserDidTapDelete()
        let deleted: Expense = try #require(deletion.deletedExpense)

        // When
        await deletion.onUserDidUndoDelete(deleted)

        // Then
        #expect(try await repositories.expenses.allExpenses() == [expense])
    }

    // MARK: - Helpers

    private func makeSUT() async throws -> ExpenseDetailViewModel {
        let repositories: Repositories = try await Repositories.inMemory()
        let expense: Expense = try await saveDinner(in: repositories)
        return makeSUT(repositories: repositories, expense: expense)
    }

    private func makeSUT(
        repositories: Repositories,
        expense: Expense,
        deletion: ExpenseDeletion? = nil
    ) -> ExpenseDetailViewModel {
        ExpenseDetailViewModel(
            repositories: repositories,
            expense: expense,
            deletion: deletion ?? ExpenseDeletion(expenses: repositories.expenses)
        )
    }

    private func saveDinner(in repositories: Repositories) async throws -> Expense {
        let draft: ExpenseDraft = ExpenseDraft(
            title: "Dinner",
            amount: Decimal(string: "1042.50"),
            currencyCode: "USD",
            place: "Sakura Sushi",
            date: .now,
            source: .voice,
            spokenText: "Dinner at Sakura Sushi"
        )
        return try await repositories.expenses.save(draft)
    }
}
