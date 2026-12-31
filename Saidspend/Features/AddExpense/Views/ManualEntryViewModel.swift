import Foundation
import SaidspendRepository
import SaidspendShared

@Observable
final class ManualEntryViewModel {
    var draft: ExpenseDraft
    // What the amount field shows. AmountInputFormatter has already cleaned it to
    // digits and the locale's decimal separator; this turns it into the draft's Decimal.
    var amountText: String = "" {
        didSet {
            draft.amount = Decimal(string: amountText, locale: Locale.current)
        }
    }

    /// True while the "Discard this expense?" alert is showing.
    var isConfirmingDiscard: Bool = false

    private(set) var categories: [ExpenseCategory] = []
    private(set) var isSaving: Bool = false

    private var originalDraft: ExpenseDraft
    private let repositories: Repositories

    init(
        repositories: Repositories,
        draft: ExpenseDraft = ExpenseDraft()
    ) {
        self.repositories = repositories
        self.draft = draft
        originalDraft = draft
    }

    // True once anything differs from how the sheet opened, so swiping it
    // down asks before throwing the entry away.
    var hasChanges: Bool {
        draft != originalDraft
    }

    var canSave: Bool {
        draft.isComplete && !isSaving
    }

    var currencySymbol: String {
        draft.currencySymbol
    }

    var currencyFractionDigits: Int {
        draft.currencyFractionDigits
    }

    // Loads the category list and starts the draft on Other.
    func onViewAppear() async {
        do {
            categories = try await repositories.categories.categories()
            if draft.categoryID == nil {
                let otherID: ExpenseCategory.ID? = categories.first(where: \.isOther)?.id
                draft.categoryID = otherID
                originalDraft.categoryID = otherID
            }
        } catch {
            assertionFailure("Couldn't load categories: \(error)")
        }
    }

    /// The view model for the form that New Category… opens.
    func makeCategoryFormViewModel() -> CategoryFormViewModel {
        CategoryFormViewModel(repositories: repositories)
    }

    /// Adds a category made from the Category menu, so the menu can show it as picked.
    func onUserDidCreateCategory(_ category: ExpenseCategory) {
        categories = categories.adding(category)
    }

    // Swiping the sheet down with unsaved edits asks before throwing them away.
    func onUserDidAttemptDismiss() {
        isConfirmingDiscard = true
    }

    // Returns true once the expense is stored, so the view can dismiss.
    func onUserDidTapSave() async -> Bool {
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
