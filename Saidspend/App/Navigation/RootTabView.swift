import SwiftUI

struct RootTabView: View {
    @State private var selection: AppTab = .home
    @State private var homeRouter: Router = Router()

    var body: some View {
        TabView(selection: $selection) {
            HomeTabView(router: homeRouter)
                .tabItem {
                    Label(String(localized: .tabHome), systemImage: "house")
                }
                .tag(AppTab.home)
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
