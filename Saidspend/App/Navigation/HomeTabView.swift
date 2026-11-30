import SwiftUI

// The Home tab's navigation stack, driven by its own Router.
struct HomeTabView: View {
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
        HomeTabView(router: Router())
    }
}
