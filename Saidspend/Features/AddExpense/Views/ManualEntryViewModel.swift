import Foundation
import SaidspendRepository

@Observable
final class ManualEntryViewModel {
    var draft: ExpenseDraft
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
