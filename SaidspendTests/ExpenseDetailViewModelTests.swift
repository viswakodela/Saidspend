import Foundation
import SaidspendModels
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SaidspendTestSupport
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
    func onUserDidTapSave_storesTheChangesAndCloses() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let expense: Expense = try await saveDinner(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: expense)
        sut.draft.title = "Lunch"
        sut.amountText = "18" + separator + "75"

        // When
        await sut.onUserDidTapSave()

        // Then
        let stored: Expense = try #require(try await repositories.expenses.expense(id: expense.id))
        #expect(sut.shouldDismiss)
        #expect(stored.title == "Lunch")
        #expect(stored.amount == Decimal(string: "18.75"))
        #expect(stored.spokenText == expense.spokenText)
        #expect(stored.updatedAt != nil)
    }

    @Test
    func onUserDidTapSave_onlyCloses_whenNothingChanged() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let expense: Expense = try await saveDinner(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: expense)

        // When
        await sut.onUserDidTapSave()

        // Then
        let stored: Expense = try #require(try await repositories.expenses.expense(id: expense.id))
        #expect(sut.shouldDismiss)
        #expect(stored.updatedAt == nil)
    }

    @Test
    func onUserDidTapSave_staysOpenAndShowsAnError_whenSavingFails() async throws {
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
        await sut.onUserDidTapSave()

        // Then
        #expect(!sut.shouldDismiss)
        #expect(sut.isShowingSaveError)
        #expect(sut.draft.title == "Lunch")
        #expect(sut.canSave)
    }

    // MARK: - Deleting

    @Test
    func onUserDidTapDelete_deletesAndCloses() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let expense: Expense = try await saveDinner(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: expense)

        // When
        await sut.onUserDidTapDelete()

        // Then
        #expect(sut.shouldDismiss)
        #expect(await repositories.expenses.lastDeletedExpense() == .one(expense))
        #expect(try await repositories.expenses.allExpenses().isEmpty)
    }

    @Test
    func onUserDidTapDelete_staysOpenAndShowsAnError_whenDeletingFails() async throws {
        // Given
        let store: Repositories = try await Repositories.inMemory()
        let expense: Expense = try await saveDinner(in: store)
        let repositories: Repositories = Repositories(
            expenses: FailingExpenseRepository(store: store.expenses, failsToDelete: true),
            categories: store.categories,
            changes: store.changes
        )
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: expense)

        // When
        await sut.onUserDidTapDelete()

        // Then
        #expect(sut.isShowingDeleteError)
        #expect(!sut.shouldDismiss)
        #expect(sut.canDelete)
        #expect(try await store.expenses.allExpenses() == [expense])
    }

    @Test
    func onUserDidTapDelete_dropsUnsavedChanges_soUndoRestoresTheSavedExpense() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let expense: Expense = try await saveDinner(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: expense)
        sut.draft.title = "Lunch"
        await sut.onUserDidTapDelete()
        let deleted: DeletedExpense = try #require(await repositories.expenses.lastDeletedExpense())
        let list: ExpenseDeletionState = ExpenseDeletionState(expenses: repositories.expenses)

        // When
        await list.onUserDidUndoDelete(deleted)

        // Then
        #expect(try await repositories.expenses.allExpenses() == [expense])
    }

    // MARK: - Repeating expenses

    @Test
    func onUserDidTapSave_asksWhichOnes_whenTheExpenseRepeats() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: rent[1])
        sut.amountText = "1300"

        // When
        await sut.onUserDidTapSave()

        // Then
        #expect(sut.isAskingWhichToChange)
        #expect(!sut.changeMessage.isEmpty)
        #expect(!sut.shouldDismiss)
        #expect(try await repositories.expenses.allExpenses().allSatisfy { $0.amount == 1200 })
    }

    @Test
    func onUserDidSaveOnlyThisOne_keepsTheOthers() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: rent[1])
        sut.amountText = "1300"

        // When
        await sut.onUserDidSaveOnlyThisOne()

        // Then
        #expect(sut.shouldDismiss)
        #expect(try await amounts(in: repositories) == [1200, 1300, 1200, 1200])
    }

    @Test
    func onUserDidSaveThisAndLater_changesThemAndKeepsRepeating() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: rent[1])
        sut.amountText = "1300"
        await sut.onUserDidTapSave()

        // When
        await sut.onUserDidSaveThisAndLater()

        // Then
        let repeatingExpense: RepeatingExpense = try #require(
            try await repositories.expenses.repeatingExpense(of: rent[1])
        )
        #expect(sut.shouldDismiss)
        #expect(repeatingExpense.amount == 1300)
        #expect(try await amounts(in: repositories) == [1200, 1300, 1300, 1300])
    }

    @Test
    func onUserDidTapDelete_staysOpenAndAsksWhichOnes_whenTheExpenseRepeats() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: rent[1])

        // When
        await sut.onUserDidTapDelete()

        // Then
        #expect(sut.isAskingWhichToDelete)
        #expect(sut.repeatsMessage == "Rent repeats every week.")
        #expect(!sut.shouldDismiss)
        #expect(try await repositories.expenses.allExpenses().count == 4)
    }

    @Test
    func onUserDidDeleteThisAndLater_deletesAndCloses() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: rent[1])

        // When
        await sut.onUserDidDeleteThisAndLater()

        // Then
        #expect(sut.shouldDismiss)
        #expect(await repositories.expenses.lastDeletedExpense()?.contains(rent[1].id) == true)
        #expect(try await repositories.expenses.allExpenses().map(\.id) == [rent[0].id])
    }

    // MARK: - Repeat and Ends

    @Test
    func onViewAppear_fillsInHowItRepeats() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: rent[1])

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.showsRepeat)
        #expect(sut.draft.repeatFrequency == .everyWeek)
        #expect(!sut.hasChanges)
    }

    @Test
    func onUserDidTapSave_asksFirst_whenHowOftenChanges() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: rent[2])
        await sut.onViewAppear()
        sut.draft.repeatFrequency = .everyThreeMonths

        // When
        await sut.onUserDidTapSave()

        // Then
        #expect(sut.isConfirmingSchedule)
        #expect(!sut.isAskingWhichToChange)
        #expect(
            sut.scheduleMessage
                == "Rent will repeat every 3 months. This changes this one and all later ones."
        )
    }

    @Test
    func onUserDidTapSave_asksToStop_whenRepeatIsSetToNever() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: rent[2])
        await sut.onViewAppear()
        sut.draft.repeatFrequency = nil

        // When
        await sut.onUserDidTapSave()

        // Then
        #expect(sut.isConfirmingStop)
        #expect(!sut.shouldDismiss)
    }

    @Test
    func onUserDidSaveThisAndLater_stopsAndKeepsPastOnes_whenRepeatIsNever() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: rent[2])
        await sut.onViewAppear()
        sut.draft.repeatFrequency = nil

        // When
        await sut.onUserDidSaveThisAndLater()

        // Then
        let left: [Expense] = try await repositories.expenses.allExpenses()
        #expect(Set(left.map(\.id)) == [rent[0].id, rent[1].id, rent[2].id])
        #expect(left.allSatisfy { $0.repeatingExpenseID == nil })
    }

    @Test
    func onUserDidTapSave_startsRepeatingWithoutAsking_whenTheExpenseDidNotRepeat() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let dinner: Expense = try await saveDinner(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: dinner)
        await sut.onViewAppear()
        sut.draft.repeatFrequency = .everyMonth

        // When
        await sut.onUserDidTapSave()

        // Then
        let stored: Expense = try #require(try await repositories.expenses.expense(id: dinner.id))
        #expect(sut.shouldDismiss)
        #expect(stored.repeatingExpenseID != nil)
        #expect(try await repositories.expenses.allExpenses().count == 2)
    }

    @Test
    func nextDateMessage_isNil_whenNoDatesAreSkipped() async throws {
        // Given
        let sut: ExpenseDetailViewModel = try await makeSUT()
        await sut.onViewAppear()

        // When
        sut.draft.repeatFrequency = .everyMonth

        // Then
        #expect(sut.nextDateMessage == nil)
    }

    @Test
    func nextDateMessage_isNil_whenItAlreadyRepeats() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: [Expense] = try await saveWeeklyRent(in: repositories)
        let sut: ExpenseDetailViewModel = makeSUT(repositories: repositories, expense: rent[0])

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.nextDateMessage == nil)
    }

    // MARK: - New category

    @Test
    func onUserDidCreateCategory_addsItBeforeOther() async throws {
        // Given
        let sut: ExpenseDetailViewModel = try await makeSUT()
        await sut.onViewAppear()
        let gym: ExpenseCategory = ExpenseCategory(
            name: "Gym",
            symbolName: "dumbbell",
            sortOrder: 8
        )

        // When
        sut.onUserDidCreateCategory(gym)

        // Then
        #expect(sut.categories.map(\.name).suffix(2) == ["Gym", "Other"])
    }

    // MARK: - Helpers

    // Oldest first.
    private func amounts(in repositories: Repositories) async throws -> [Decimal] {
        try await repositories.expenses.allExpenses()
            .sorted { $0.date < $1.date }
            .map(\.amount)
    }

    private func makeSUT() async throws -> ExpenseDetailViewModel {
        let repositories: Repositories = try await Repositories.inMemory()
        let expense: Expense = try await saveDinner(in: repositories)
        return makeSUT(repositories: repositories, expense: expense)
    }

    private func makeSUT(
        repositories: Repositories,
        expense: Expense
    ) -> ExpenseDetailViewModel {
        ExpenseDetailViewModel(repositories: repositories, expense: expense)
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
