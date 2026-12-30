import Foundation

/// Screens pushed onto the Home tab.
public enum HomeRoute: Hashable {
    case allExpenses
    case expense(id: UUID)
    case settings
    case categories
    case repeatingExpenses
    case privacy

    /// True for a list of expenses, which shows the Undo message after a delete.
    var isExpenseList: Bool {
        switch self {
        case .allExpenses, .repeatingExpenses:
            true
        case .expense, .settings, .categories, .privacy:
            false
        }
    }
}
