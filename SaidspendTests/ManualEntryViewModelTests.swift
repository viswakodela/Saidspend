import Foundation
import SaidspendRepository
import Testing
@testable import Saidspend

@MainActor
@Suite("Manual entry view model", .tags(.addExpense))
struct ManualEntryViewModelTests {
    private func makeViewModel() async throws -> ManualEntryViewModel {
        let repositories: Repositories = try await Repositories.inMemory()
        return ManualEntryViewModel(
            repositories: repositories,
            draft: ExpenseDraft(currencyCode: "USD")
        )
    }

    @Test func amountTextBecomesTheDraftAmount() async throws {
        let viewModel: ManualEntryViewModel = try await makeViewModel()
        let separator: String = Locale.current.decimalSeparator ?? "."
        viewModel.amountText = "18" + separator + "75"
        #expect(viewModel.draft.amount == Decimal(string: "18.75"))
        #expect(viewModel.canSave)
    }

    @Test func emptyAmountCannotBeSaved() async throws {
        let viewModel: ManualEntryViewModel = try await makeViewModel()
        viewModel.amountText = "5"
        viewModel.amountText = ""
        #expect(viewModel.draft.amount == nil)
        #expect(!viewModel.canSave)
    }

    @Test func startsOnOther() async throws {
        let viewModel: ManualEntryViewModel = try await makeViewModel()
        await viewModel.onViewAppear()
        let other: ExpenseCategory? = viewModel.categories.first(where: \.isOther)
        #expect(viewModel.draft.categoryID == other?.id)
    }

    @Test func dollarsAllowTwoDecimalPlaces() async throws {
        let viewModel: ManualEntryViewModel = try await makeViewModel()
        #expect(viewModel.currencyFractionDigits == 2)
    }
}
