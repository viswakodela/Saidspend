import SwiftUI

// Holds one tab's navigation path. Each tab gets its own router, injected into
// that tab's stack, so screens push with `router.path.append(route)` and never
// use NavigationLink.
@Observable
final class Router {
    var path: NavigationPath = NavigationPath()

    func popToRoot() {
        path = NavigationPath()
    }
}
