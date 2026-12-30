import CoreNavigation
import SaidspendPreviews
import SwiftUI

struct RootTabView: View {
    @State private var selection: AppTab = .home
    @State private var homeRouter: Router = Router()
    @State private var screenBottomSafeArea: CGFloat = 0

    var body: some View {
        TabView(selection: $selection) {
            HomeTabView(router: homeRouter)
                .tabItem {
                    Label(String(localized: .tabHome), systemImage: "house")
                }
                .tag(AppTab.home)
        }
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
