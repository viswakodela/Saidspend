import CoreNavigation
import SaidspendPreviews
import SaidspendRepository
import SwiftUI

struct AllExpensesView: View {
    @Environment(Repositories.self) private var repositories

    var body: some View {
        AllExpensesContentView(repositories: repositories)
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
