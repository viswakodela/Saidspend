import CoreNavigation
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SwiftUI

struct AllExpensesView: View {
    @Environment(Repositories.self) private var repositories
    @Environment(ExpenseDeletionState.self) private var deletion

    var body: some View {
        AllExpensesContentView(repositories: repositories, deletion: deletion)
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        NavigationStack {
            AllExpensesView()
        }
        .environment(Router())
    }
}
#endif
