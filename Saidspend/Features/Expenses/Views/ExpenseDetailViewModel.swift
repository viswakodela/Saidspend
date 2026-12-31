import Foundation
import OSLog
import SaidspendRepository
import SaidspendShared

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
    var isShowingDeleteError: Bool = false
    /// True while asking whether to change only this one, or this and all later ones.
    var isAskingWhichToChange: Bool = false
    /// True while asking whether to delete only this one, or this and all later ones.
    var isAskingWhichToDelete: Bool = false
    /// True while asking before changing how often it repeats or when it ends.
    var isConfirmingSchedule: Bool = false
    /// True while asking before Repeat set to Never stops it.
    var isConfirmingStop: Bool = false
    /// How it will repeat, for under the schedule question.
    private(set) var scheduleMessage: String = ""
    /// What changing all later ones would do, for under that question.
    private(set) var changeMessage: String = ""
    /// How often the expense repeats, for under the delete question.
    private(set) var repeatsMessage: String = ""

    private(set) var categories: [ExpenseCategory] = []
    private(set) var isSaving: Bool = false
    private(set) var isDeleting: Bool = false
    /// False until the screen knows how the expense repeats, so Repeat never shows a wrong choice.
    private(set) var showsRepeat: Bool = false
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

    /// Says when the next one is after turning Repeat on for an old expense. Nil otherwise.
    var nextDateMessage: String? {
        guard showsRepeat,
              repeatingExpense == nil,
              let frequency = draft.repeatFrequency,
              let nextDate = draft.nextDateAfterSkipping() else {
            return nil
        }
        let date: String = DateRanges().monthAndDay(for: nextDate)
        switch frequency {
        case .everyWeek, .everyTwoWeeks:
            return String(localized: .repeatNextOneWeeks(date))
        case .everyMonth, .everyThreeMonths:
            return String(localized: .repeatNextOneMonths(date))
        case .everyYear:
            return String(localized: .repeatNextOneYears(date))
        }
    }

    private var repeatingExpense: RepeatingExpense?

    // MARK: - Dependencies

    private var originalDraft: ExpenseDraft
    private let repositories: Repositories

    // MARK: - Constants

    private static let logger: Logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Saidspend",
        category: "ExpenseDetail"
    )

    // MARK: - Init

    init(repositories: Repositories, expense: Expense) {
        let draft: ExpenseDraft = ExpenseDraft(editing: expense)
        self.repositories = repositories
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
        do {
            try await loadRepeatingExpense()
        } catch {
            Self.logger.error("The repeating expense couldn't load: \(error)")
        }
    }

    // MARK: - Category form

    /// The view model for the form that New Category… opens.
    func makeCategoryFormViewModel() -> CategoryFormViewModel {
        CategoryFormViewModel(repositories: repositories)
    }

    // MARK: - User actions

    /// Adds a category made from the Category menu, so the menu can show it as picked.
    func onUserDidCreateCategory(_ category: ExpenseCategory) {
        categories = categories.adding(category)
    }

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
            try await loadRepeatingExpense()
            guard let repeatingExpense else {
                await saveNotRepeatingYet()
                return
            }
            guard draft.repeatSchedule == repeatingExpense.schedule else {
                confirmNewSchedule()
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
            showDeleteError(error)
        }
    }

    func onUserDidDeleteOnlyThisOne() async {
        await delete {
            try await repositories.expenses.delete(expense.id)
        }
    }

    func onUserDidDeleteThisAndLater() async {
        await delete {
            try await repositories.expenses.deleteThisAndLater(expense.id)
        }
    }

    // MARK: - Helpers

    // The draft opens without a schedule, because an `Expense` doesn't carry one. Loads it once.
    private func loadRepeatingExpense() async throws {
        guard !showsRepeat else {
            return
        }
        repeatingExpense = try await repositories.expenses.repeatingExpense(of: expense)
        draft.repeatSchedule = repeatingExpense?.schedule
        originalDraft.repeatSchedule = repeatingExpense?.schedule
        showsRepeat = true
    }

    private func saveNotRepeatingYet() async {
        if draft.repeatSchedule == nil {
            await onUserDidSaveOnlyThisOne()
        } else {
            await onUserDidSaveThisAndLater()
        }
    }

    // A new schedule always applies to this one and all later ones.
    private func confirmNewSchedule() {
        guard let schedule = draft.repeatSchedule else {
            isConfirmingStop = true
            return
        }
        let name: String = expense.displayName
        let howOften: String = schedule.frequency.name.lowercased()
        if let endDate = schedule.endDate {
            let endDay: String = DateRanges().monthAndDay(for: endDate)
            scheduleMessage = String(localized: .repeatingWillRepeatUntil(name, howOften, endDay))
        } else {
            scheduleMessage = String(localized: .repeatingWillRepeat(name, howOften))
        }
        isConfirmingSchedule = true
    }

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

    // Changes that weren't saved are dropped, so Undo brings back the expense as it was. The list
    // offers Undo when it's back.
    private func delete(_ delete: () async throws -> Void) async {
        isDeleting = true
        defer {
            isDeleting = false
        }
        do {
            try await delete()
            shouldDismiss = true
        } catch {
            showDeleteError(error)
        }
    }

    private func showSaveError(_ error: any Error) {
        Self.logger.error("The expense couldn't be updated: \(error)")
        isShowingSaveError = true
    }

    private func showDeleteError(_ error: any Error) {
        Self.logger.error("The expense couldn't be deleted: \(error)")
        isShowingDeleteError = true
    }
}
