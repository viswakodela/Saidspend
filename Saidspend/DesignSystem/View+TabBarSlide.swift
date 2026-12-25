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

// An invisible view controller, there only to find the tab bar SwiftUI made and move it.
private struct TabBarSlider: UIViewControllerRepresentable {
    let isAway: Bool

    func makeUIViewController(context: Context) -> UIViewController {
        UIViewController()
    }

    func updateUIViewController(_ controller: UIViewController, context: Context) {
        guard #available(iOS 18, *), let tabBar = controller.tabBarController?.tabBar else {
            return
        }
        let transform: CGAffineTransform = isAway
            ? CGAffineTransform(translationX: 0, y: tabBar.bounds.height)
            : .identity
        guard tabBar.transform != transform else {
            return
        }
        context.animate {
            tabBar.transform = transform
        }
    }
}
