import Foundation
import SaidspendModels
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SaidspendTestSupport
import Testing
@testable import Saidspend

@MainActor
@Suite("Manual entry view model", .tags(.addExpense))
struct ManualEntryViewModelTests {
    @Test
    func amountText_setsTheDraftAmount() async throws {
        // Given
        let sut: ManualEntryViewModel = try await makeSUT()
        let separator: String = Locale.current.decimalSeparator ?? "."

        // When
        sut.amountText = "18" + separator + "75"

        // Then
        #expect(sut.draft.amount == Decimal(string: "18.75"))
    }

    @Test
    func canSave_isFalse_whenAmountIsCleared() async throws {
        // Given
        let sut: ManualEntryViewModel = try await makeSUT()
        sut.amountText = "5"

        // When
        sut.amountText = ""

        // Then
        #expect(sut.draft.amount == nil)
        #expect(!sut.canSave)
    }

    @Test
    func onViewAppear_selectsOther() async throws {
        // Given
        let sut: ManualEntryViewModel = try await makeSUT()

        // When
        await sut.onViewAppear()

        // Then
        let other: ExpenseCategory? = sut.categories.first(where: \.isOther)
        #expect(sut.draft.categoryID == other?.id)
    }

    @Test
    func currencyFractionDigits_isTwo_forDollars() async throws {
        // When
        let sut: ManualEntryViewModel = try await makeSUT()

        // Then
        #expect(sut.currencyFractionDigits == 2)
    }

    @Test
    func hasChanges_isFalse_whenOpened() async throws {
        // Given
        let sut: ManualEntryViewModel = try await makeSUT()

        // When
        await sut.onViewAppear()

        // Then
        #expect(!sut.hasChanges)
    }

    @Test
    func hasChanges_isTrue_whenAFieldIsTyped() async throws {
        // Given
        let sut: ManualEntryViewModel = try await makeSUT()
        await sut.onViewAppear()

        // When
        sut.draft.place = "City Cab"

        // Then
        #expect(sut.hasChanges)
    }

    @Test
    func hasChanges_isFalse_whenAFieldIsClearedAgain() async throws {
        // Given
        let sut: ManualEntryViewModel = try await makeSUT()
        await sut.onViewAppear()
        sut.amountText = "4"

        // When
        sut.amountText = ""

        // Then
        #expect(!sut.hasChanges)
    }

    @Test
    func onUserDidAttemptDismiss_asksBeforeDiscarding() async throws {
        // Given
        let sut: ManualEntryViewModel = try await makeSUT()

        // When
        sut.onUserDidAttemptDismiss()

        // Then
        #expect(sut.isConfirmingDiscard)
    }

    @Test
    func canSave_isTrue_whenAmountAndTitleAreSet() async throws {
        // Given
        let sut: ManualEntryViewModel = try await makeSUT()

        // When
        sut.amountText = "12"
        sut.draft.title = "Taxi home"

        // Then
        #expect(sut.canSave)
    }

    @Test
    func onUserDidTapSave_addsTheNextOne_whenItRepeats() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: ManualEntryViewModel = ManualEntryViewModel(repositories: repositories)
        sut.draft.title = "Rent"
        sut.amountText = "1200"
        sut.draft.repeatFrequency = .everyMonth

        // When
        let isSaved: Bool = await sut.onUserDidTapSave()

        // Then
        let saved: [Expense] = try await repositories.expenses.allExpenses()
        #expect(isSaved)
        #expect(saved.count == 2)
        #expect(saved.allSatisfy { $0.repeatingExpenseID != nil })
    }

    @Test
    func canSave_isFalse_whenTitleIsMissing() async throws {
        // Given
        let sut: ManualEntryViewModel = try await makeSUT()

        // When
        sut.amountText = "12"
        sut.draft.place = "City Cab"

        // Then
        #expect(!sut.canSave)
    }

    @Test
    func canSave_isFalse_whenAmountIsMissing() async throws {
        // Given
        let sut: ManualEntryViewModel = try await makeSUT()

        // When
        sut.draft.title = "Taxi home"

        // Then
        #expect(!sut.canSave)
    }

    // MARK: - New category

    @Test
    func onUserDidCreateCategory_addsItBeforeOther() async throws {
        // Given
        let sut: ManualEntryViewModel = try await makeSUT()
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

    private func makeSUT() async throws -> ManualEntryViewModel {
        let repositories: Repositories = try await Repositories.inMemory()
        return ManualEntryViewModel(
            repositories: repositories,
            draft: ExpenseDraft(currencyCode: "USD")
        )
    }
}
