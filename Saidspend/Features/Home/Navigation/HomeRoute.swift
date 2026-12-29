import SaidspendRepository
import SwiftUI

// Screens pushed onto the Home tab's NavigationPath.
enum HomeRoute: Hashable {
    case allExpenses
    /// `deletion` is the list's own, so its message with Undo shows there after a delete.
    case expense(Expense, deletion: ExpenseDeletion)
    case settings
    case categories
    case repeatingExpenses
    case privacy

    @ViewBuilder
    var destination: some View {
        switch self {
        case .allExpenses:
            AllExpensesView()
        case .expense(let expense, let deletion):
            ExpenseDetailView(expense: expense, deletion: deletion)
        case .settings:
            SettingsView()
        case .categories:
            CategoriesView()
        case .repeatingExpenses:
            RepeatingExpensesView()
        case .privacy:
            PrivacyView()
        }
    }
}
