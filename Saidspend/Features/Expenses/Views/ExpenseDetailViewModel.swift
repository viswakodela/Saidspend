import Foundation
import OSLog
import SaidspendRepository

@Observable
final class ExpenseDetailViewModel {
    // MARK: - State

    /// The expense as it was when the screen opened.
    let expense: Expense
    var draft: ExpenseDraft
    // What the amount field shows. AmountInputFormatter has already cleaned it to
    // digits and the locale's decimal separator; this turns it into the draft's Decimal.
    var amountText: String {
        didSet {
            draft.amount = Decimal(string: amountText, locale: Locale.current)
        }
    }

    /// True while the "Discard changes?" alert is showing.
    var isConfirmingDiscard: Bool = false
    var isShowingSaveError: Bool = false

    private(set) var categories: [ExpenseCategory] = []
    private(set) var isSaving: Bool = false
    private(set) var isDeleting: Bool = false

    var hasChanges: Bool {
        draft != originalDraft
    }

    var canSave: Bool {
        draft.isComplete && !isSaving && !isDeleting
    }

    var canDelete: Bool {
        !isSaving && !isDeleting
    }

    /// The picked category, or the saved one until the list has loaded.
    var category: ExpenseCategory {
        categories.first { $0.id == draft.categoryID } ?? expense.category
    }

    // MARK: - Dependencies

    private let originalDraft: ExpenseDraft
    private let repositories: Repositories
    private let deletion: ExpenseDeletion

    // MARK: - Constants

    private static let logger: Logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Saidspend",
        category: "ExpenseDetail"
    )

    // MARK: - Init

    init(
        repositories: Repositories,
        expense: Expense,
        deletion: ExpenseDeletion
    ) {
        let draft: ExpenseDraft = ExpenseDraft(editing: expense)
        self.repositories = repositories
        self.deletion = deletion
        self.expense = expense
        self.draft = draft
        originalDraft = draft
        amountText = expense.amount.formatted(
            .number
                .grouping(.never)
                .precision(.fractionLength(draft.currencyFractionDigits))
        )
    }

    // MARK: - Entry point

    func onViewAppear() async {
        do {
            categories = try await repositories.categories.categories()
        } catch {
            Self.logger.error("The categories couldn't load: \(error)")
        }
    }

    // MARK: - User actions

    /// The screen's own back button, which shows only while there are changes.
    func onUserDidTapBack() {
        isConfirmingDiscard = true
    }

    /// Returns true once the changes are stored, so the view can go back. With nothing changed
    /// it writes nothing, because `updatedAt` says whether the user has edited the expense.
    func onUserDidTapSave() async -> Bool {
        guard canSave else {
            return false
        }
        guard hasChanges else {
            return true
        }
        isSaving = true
        defer {
            isSaving = false
        }
        do {
            try await repositories.expenses.update(expense.id, with: draft)
            return true
        } catch {
            Self.logger.error("The expense couldn't be updated: \(error)")
            isShowingSaveError = true
            return false
        }
    }
    /// Deletes the saved expense. Changes that weren't saved are dropped, so Undo brings back
    /// the expense as it was.
    func onUserDidTapDelete() async {
        guard canDelete else {
            return
        }
        isDeleting = true
        defer {
            isDeleting = false
        }
        await deletion.onUserDidTapDelete(expense)
    }
}
