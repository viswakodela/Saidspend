import SaidspendRepository
import SaidspendShared

// Screens pushed onto the Home tab's NavigationPath.
public enum HomeRoute: Hashable {
    case allExpenses
    /// `deletion` is the list's own, so its message with Undo shows there after a delete.
    case expense(Expense, deletion: ExpenseDeletionState)
    case settings
    case categories
    case repeatingExpenses
    case privacy
}
