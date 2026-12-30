import CoreNavigation
import SaidspendPreviews
import SaidspendRepository
import SwiftUI

// Reads the store from the environment and hands it to HomeContentView's init.
// The environment isn't available in a view's init, only in its body, so the
// view that owns the view model sits one level below the view that reads it.
struct HomeView: View {
    @Environment(Repositories.self) private var repositories

    var body: some View {
        HomeContentView(repositories: repositories)
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        HomeTabView(router: Router())
    }
}
#endif
