import Foundation
import OSLog
import SaidspendRepository
import SaidspendShared

// Gets the expense for the detail screen, which is opened with only its id.
@Observable
final class ExpenseDetailLoadingViewModel {
    // MARK: - State

    /// The detail screen's view model. Nil until the expense has loaded.
    private(set) var detail: ExpenseDetailViewModel?
    /// Set when there's no expense to show. The view then goes back.
    private(set) var shouldDismiss: Bool = false

    // MARK: - Dependencies

    private let expenseID: Expense.ID
    private let repositories: Repositories
    private let deletion: ExpenseDeletionState

    // MARK: - Constants

    private static let logger: Logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Saidspend",
        category: "ExpenseDetail"
    )

    // MARK: - Init

    init(
        expenseID: Expense.ID,
        repositories: Repositories,
        deletion: ExpenseDeletionState
    ) {
        self.expenseID = expenseID
        self.repositories = repositories
        self.deletion = deletion
    }

    // MARK: - Entry point

    /// Loads the expense once. The detail screen keeps the one it opened with.
    func onViewAppear() async {
        guard detail == nil else {
            return
        }
        do {
            guard let expense = try await repositories.expenses.expense(id: expenseID) else {
                Self.logger.notice("The expense no longer exists")
                shouldDismiss = true
                return
            }
            detail = ExpenseDetailViewModel(
                repositories: repositories,
                expense: expense,
                deletion: deletion
            )
        } catch {
            Self.logger.error("The expense couldn't load: \(error)")
            shouldDismiss = true
        }
    }
}
