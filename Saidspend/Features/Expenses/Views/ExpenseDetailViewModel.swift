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
    /// True while asking whether to change only this one, or this and all later ones.
    var isAskingWhichToChange: Bool = false
    /// True while asking whether to delete only this one, or this and all later ones.
    var isAskingWhichToDelete: Bool = false
    /// What changing all later ones would do, for under that question.
    private(set) var changeMessage: String = ""
    /// How often the expense repeats, for under the delete question.
    private(set) var repeatsMessage: String = ""

    private(set) var categories: [ExpenseCategory] = []
    private(set) var isSaving: Bool = false
    private(set) var isDeleting: Bool = false
    /// Set when there's nothing left to do on the screen. The view then goes back.
    private(set) var shouldDismiss: Bool = false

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

    /// Stores the changes, then closes the screen. One that repeats asks which ones to change first.
    /// With nothing changed it only closes, because `updatedAt` says whether the user has edited
    /// the expense.
    func onUserDidTapSave() async {
        guard canSave else {
            return
        }
        guard hasChanges else {
            shouldDismiss = true
            return
        }
        do {
            guard let repeatingExpense = try await repositories.expenses.repeatingExpense(of: expense) else {
                await onUserDidSaveOnlyThisOne()
                return
            }
            let change: RepeatingExpenseChange = RepeatingExpenseChange(
                expense: expense,
                newDate: draft.date,
                repeatingExpense: repeatingExpense,
                laterExpenses: try await repositories.expenses.laterExpenses(than: expense.id),
                dateRanges: DateRanges()
            )
            changeMessage = change.message
            isAskingWhichToChange = true
        } catch {
            showSaveError(error)
        }
    }

    func onUserDidSaveOnlyThisOne() async {
        await save {
            try await repositories.expenses.update(expense.id, with: draft)
        }
    }

    func onUserDidSaveThisAndLater() async {
        await save {
            // The store reads the draft's schedule as the new one, and nil would stop it repeating.
            let repeatingExpense: RepeatingExpense? = try await repositories.expenses.repeatingExpense(of: expense)
            var draft: ExpenseDraft = draft
            draft.repeatSchedule = repeatingExpense?.schedule
            try await repositories.expenses.updateThisAndLater(expense.id, with: draft)
        }
    }

    /// Deletes the saved expense and closes the screen. One that repeats asks which ones first.
    func onUserDidTapDelete() async {
        guard canDelete else {
            return
        }
        do {
            guard let repeatingExpense = try await repositories.expenses.repeatingExpense(of: expense) else {
                await onUserDidDeleteOnlyThisOne()
                return
            }
            repeatsMessage = repeatingExpense.schedule.frequency.sentence(for: expense.displayName)
            isAskingWhichToDelete = true
        } catch {
            Self.logger.error("The repeating expense couldn't load: \(error)")
            shouldDismiss = true
            deletion.isShowingDeleteError = true
        }
    }

    func onUserDidDeleteOnlyThisOne() async {
        await closeScreen {
            await deletion.onUserDidDeleteOnlyThisOne(expense)
        }
    }

    func onUserDidDeleteThisAndLater() async {
        await closeScreen {
            await deletion.onUserDidDeleteThisAndLater(expense)
        }
    }

    // MARK: - Helpers

    private func save(_ update: () async throws -> Void) async {
        isSaving = true
        defer {
            isSaving = false
        }
        do {
            try await update()
            shouldDismiss = true
        } catch {
            showSaveError(error)
        }
    }

    // Changes that weren't saved are dropped, so Undo brings back the expense as it was. Closes
    // the screen first, so the list is there to show the message or the error.
    private func closeScreen(andDelete delete: () async -> Void) async {
        isDeleting = true
        defer {
            isDeleting = false
        }
        shouldDismiss = true
        await delete()
    }

    private func showSaveError(_ error: any Error) {
        Self.logger.error("The expense couldn't be updated: \(error)")
        isShowingSaveError = true
    }
}
