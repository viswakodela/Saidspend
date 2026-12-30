import Observation

/// Where one window of the app is: the selected tab, the screens open in it, and the
/// add-expense sheet. Each window has one, shared by every screen, so screens push with
/// `router.homePath.append(.settings)` and never use NavigationLink.
@Observable
public final class Router {
    public var selectedTab: AppTab = .home
    /// The screens pushed onto Home, the top one last.
    public var homePath: [HomeRoute] = []
    public var addExpenseSheet: AddExpenseSheet?

    public init() {}

    /// Closes every screen pushed onto the selected tab.
    public func popToRoot() {
        switch selectedTab {
        case .home:
            homePath = []
        }
    }

    /// True while this screen is the one in front. Nil is Home itself. The lists share one
    /// Undo message, and only the one in front shows it.
    public func isOnTop(_ route: HomeRoute?) -> Bool {
        homePath.last == route
    }

    /// True when going to `newPath` leaves a list of expenses, so its Undo message goes with it.
    public func leavesExpenseList(goingTo newPath: [HomeRoute]) -> Bool {
        homePath.contains { route in
            route.isExpenseList && !newPath.contains(route)
        }
    }
}
