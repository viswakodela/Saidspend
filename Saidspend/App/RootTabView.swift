import SwiftUI

enum AppTab: Hashable {
    case home
}

// Holds one tab's navigation path. Each tab gets its own router, injected into
// that tab's stack, so screens push with `router.path.append(route)` and never
// use NavigationLink.
@Observable
final class Router {
    var path = NavigationPath()

    func popToRoot() {
        path = NavigationPath()
    }
}

struct RootTabView: View {
    @State private var selection: AppTab = .home
    @State private var homeRouter = Router()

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

private struct HomeTabView: View {
    @Bindable var router: Router

    var body: some View {
        NavigationStack(path: $router.path) {
            HomeView()
                .navigationDestination(for: HomeRoute.self) { route in
                    route.destination
                }
        }
        .environment(router)
    }
}

#Preview {
    PreviewStoreView {
        RootTabView()
    }
}
