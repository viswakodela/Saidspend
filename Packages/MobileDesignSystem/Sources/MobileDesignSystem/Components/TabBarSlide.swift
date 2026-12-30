import SwiftUI
import UIKit // rule-ok: SwiftUI can only fade the tab bar out, not slide it

extension View {
    /// Slides the system tab bar off the bottom of the screen while `isAway` is true, with the
    /// animation SwiftUI is using for the change. The safe area keeps its size, so nothing on
    /// screen moves. Needs iOS 18; before that the tab bar stays put.
    public func slidesTabBarAway(_ isAway: Bool) -> some View {
        background {
            TabBarSlider(isAway: isAway)
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
        }
    }
}

private struct TabBarSlider: UIViewControllerRepresentable {
    let isAway: Bool

    func makeUIViewController(context: Context) -> TabBarSliderViewController {
        TabBarSliderViewController()
    }

    func updateUIViewController(_ controller: TabBarSliderViewController, context: Context) {
        guard #available(iOS 18, *), controller.isAway != isAway else {
            return
        }
        context.animate {
            controller.isAway = isAway
        }
    }
}

// An invisible view controller, there only to find the tab bar SwiftUI made and move it.
// Not private, so its tests can reach it.
final class TabBarSliderViewController: UIViewController {
    var isAway: Bool = false {
        didSet {
            moveTabBar()
        }
    }

    // The thin outline around the tab bar reaches a little past its own height.
    private static let outlineSpace: CGFloat = 8

    // The tab bar has another height once the screen has turned, so it moves by another distance.
    override func viewWillTransition(
        to size: CGSize,
        with coordinator: any UIViewControllerTransitionCoordinator
    ) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate { [weak self] _ in
            self?.moveTabBar()
        } completion: { [weak self] _ in
            self?.moveTabBar()
        }
    }

    // Moves what's inside the tab bar, not the bar itself. UIKit places the bar again whenever it
    // likes, such as on the way back from a screen that hides it or when the phone turns, and
    // gets it wrong if the bar has a `transform`.
    private func moveTabBar() {
        guard let tabBar = tabBarController?.tabBar else {
            return
        }
        tabBar.bounds.origin.y = isAway ? -(tabBar.bounds.height + Self.outlineSpace) : 0
        // The empty bar would take the taps meant for the buttons that move into its place.
        tabBar.isUserInteractionEnabled = !isAway
    }
}
