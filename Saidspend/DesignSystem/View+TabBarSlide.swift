import SwiftUI
import UIKit // rule-ok: SwiftUI can only fade the tab bar out, not slide it

extension View {
    /// Slides the system tab bar off the bottom of the screen while `isAway` is true, with the
    /// animation SwiftUI is using for the change. The safe area keeps its size, so nothing on
    /// screen moves. Needs iOS 18; before that the tab bar stays put.
    func slidesTabBarAway(_ isAway: Bool) -> some View {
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
private final class TabBarSliderViewController: UIViewController {
    var isAway: Bool = false {
        didSet {
            moveTabBar()
        }
    }

    private var isScreenTurning: Bool = false

    // The thin outline around the tab bar reaches a little past its own height.
    private static let outlineSpace: CGFloat = 8

    // UIKit places the tab bar again when the screen turns, and gets it wrong while the bar is
    // moved. So the bar goes back first, unseen, and moves away again once the turn is done.
    override func viewWillTransition(
        to size: CGSize,
        with coordinator: any UIViewControllerTransitionCoordinator
    ) {
        super.viewWillTransition(to: size, with: coordinator)
        guard isAway, let tabBar = tabBarController?.tabBar else {
            return
        }
        isScreenTurning = true
        tabBar.transform = .identity
        // An empty mask hides all of it. UIKit sets `alpha` back to 1 during the turn.
        tabBar.layer.mask = CALayer()
        coordinator.animate(alongsideTransition: nil) { [weak self] _ in
            self?.isScreenTurning = false
            self?.moveTabBar()
            tabBar.layer.mask = nil
        }
    }

    private func moveTabBar() {
        guard !isScreenTurning, let tabBar = tabBarController?.tabBar else {
            return
        }
        tabBar.transform = isAway
            ? CGAffineTransform(translationX: 0, y: tabBar.bounds.height + Self.outlineSpace)
            : .identity
    }
}
