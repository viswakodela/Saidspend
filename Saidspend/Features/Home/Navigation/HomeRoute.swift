import SwiftUI

// Screens pushed onto the Home tab's NavigationPath.
enum HomeRoute: Hashable {
    case allExpenses

    @ViewBuilder
    var destination: some View {
        switch self {
        case .allExpenses:
            AllExpensesView()
        }
    }
}
