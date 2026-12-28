import SaidspendRepository
import SwiftUI

// Screens pushed onto the Home tab's NavigationPath.
enum HomeRoute: Hashable {
    case allExpenses
    case expense(Expense)

    @ViewBuilder
    var destination: some View {
        switch self {
        case .allExpenses:
            AllExpensesView()
        case .expense(let expense):
            ExpenseDetailView(expense: expense)
        }
    }
}
