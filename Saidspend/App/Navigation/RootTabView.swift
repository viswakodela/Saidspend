import CoreNavigation
import SaidspendPreviews
import SwiftUI

// One window of the app. Its router is made once here and shared by every screen in it, so two
// windows on an iPad don't affect each other.
struct RootTabView: View {
    @State private var router: Router = Router()
    @State private var screenBottomSafeArea: CGFloat = 0

    var body: some View {
        TabView(selection: $router.selectedTab) {
            HomeTabView()
                .tabItem {
                    Label(String(localized: .tabHome), systemImage: "house")
                }
                .tag(AppTab.home)
        }
        .environment(router)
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
