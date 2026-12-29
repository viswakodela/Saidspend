import SwiftUI

// Holds one tab's navigation path and which add-expense sheet is open. Each tab gets
// its own router, injected into that tab's stack, so screens push with
// `router.path.append(route)` and never use NavigationLink.
@Observable
public final class Router {
    public var path: NavigationPath = NavigationPath()
    public var addExpenseSheet: AddExpenseSheet?

    public init() {}

    public func popToRoot() {
        path = NavigationPath()
    }
}
