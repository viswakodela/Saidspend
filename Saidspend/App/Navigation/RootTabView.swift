import CoreNavigation
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SwiftUI

// Reads the store and hands it to the content view, which needs it to create the window's
// ExpenseDeletionState.
struct RootTabView: View {
    @Environment(Repositories.self) private var repositories

    var body: some View {
        RootTabContentView(repositories: repositories)
    }
}

// One window of the app. Its router and its Undo are made once here and shared by every screen
// in it, so two windows on an iPad don't affect each other.
private struct RootTabContentView: View {
    @State private var router: Router = Router()
    @State private var deletion: ExpenseDeletionState
    @State private var screenBottomSafeArea: CGFloat = 0

    init(repositories: Repositories) {
        _deletion = State(initialValue: ExpenseDeletionState(expenses: repositories.expenses))
    }

    var body: some View {
        TabView(selection: $router.selectedTab) {
            HomeTabView()
                .tabItem {
                    Label(String(localized: .tabHome), systemImage: "house")
                }
                .tag(AppTab.home)
        }
        .environment(router)
        .environment(deletion)
        .environment(\.screenBottomSafeArea, screenBottomSafeArea)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.safeAreaInsets.bottom
        } action: { newBottomSafeArea in
            screenBottomSafeArea = newBottomSafeArea
        }
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        RootTabView()
    }
}
#endif
