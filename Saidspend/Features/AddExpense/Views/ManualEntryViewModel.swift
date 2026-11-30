import Foundation
import SaidspendRepository

@Observable
final class ManualEntryViewModel {
    var draft: ExpenseDraft
    private(set) var categories: [ExpenseCategory] = []
    private(set) var isSaving: Bool = false

    private let repositories: Repositories

    init(
        repositories: Repositories,
        draft: ExpenseDraft = ExpenseDraft()
    ) {
        self.repositories = repositories
        self.draft = draft
    }

    var canSave: Bool {
        draft.isComplete && !isSaving
    }

    var currencySymbol: String {
        let formatter: NumberFormatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = draft.currencyCode
        return formatter.currencySymbol
    }

    // Loads the category list and starts the draft on Other.
    func onViewAppear() async {
        do {
            categories = try await repositories.categories.categories()
            if draft.categoryID == nil {
                draft.categoryID = categories.first(where: \.isOther)?.id
            }
        } catch {
            assertionFailure("Couldn't load categories: \(error)")
        }
    }

    // Returns true once the expense is stored, so the view can dismiss.
    func save() async -> Bool {
        guard canSave else {
            return false
        }
        isSaving = true
        defer {
            isSaving = false
        }
        do {
            try await repositories.expenses.save(draft)
            return true
        } catch {
            assertionFailure("Couldn't save expense: \(error)")
            return false
        }
    }
}
