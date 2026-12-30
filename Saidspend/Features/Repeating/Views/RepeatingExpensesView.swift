import CoreNavigation
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SwiftUI

// Reads the store and hands it to the content view, which needs it to create its view model.
struct RepeatingExpensesView: View {
    @Environment(Repositories.self) private var repositories
    @Environment(ExpenseDeletionState.self) private var deletion

    var body: some View {
        RepeatingExpensesContentView(repositories: repositories, deletion: deletion)
    }
}

#if DEBUG
#Preview("Light") {
    PreviewStoreView {
        NavigationStack {
            RepeatingExpensesView()
        }
        .environment(Router())
    }
}

#Preview("Dark") {
    PreviewStoreView {
        NavigationStack {
            RepeatingExpensesView()
        }
        .environment(Router())
    }
    .preferredColorScheme(.dark)
}

#Preview("Nothing repeats") {
    PreviewStoreView(sampleData: false) {
        NavigationStack {
            RepeatingExpensesView()
        }
        .environment(Router())
    }
}
#endif
