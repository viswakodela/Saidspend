import SaidspendShared
import SwiftUI

extension HomeRoute {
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
