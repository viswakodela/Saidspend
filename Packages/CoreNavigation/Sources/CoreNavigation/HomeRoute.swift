import Foundation

/// Screens pushed onto the Home tab.
public enum HomeRoute: Hashable {
    case allExpenses
    case expense(id: UUID)
    case settings
    case categories
    case repeatingExpenses
    case privacy
}
