import CoreNavigation
import SwiftUI

extension HomeRoute {
    @ViewBuilder
    var destination: some View {
        switch self {
        case .allExpenses:
            AllExpensesView()
        case .expense(let id):
            ExpenseDetailView(expenseID: id)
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
