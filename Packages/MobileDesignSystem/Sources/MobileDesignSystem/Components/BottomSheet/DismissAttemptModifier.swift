import SwiftUI
import UIKit

public extension View {
    /// Inside a sheet: while `isBlocked` is true, swiping the sheet down doesn't close it
    /// and calls `onAttempt` instead, so the screen can ask "Discard changes?".
    ///
    /// ```swift
    /// form
    ///     .blocksDismiss(viewModel.hasChanges) {
    ///         isConfirmingDiscard = true
    ///     }
    /// ```
    func blocksDismiss(
        _ isBlocked: Bool,
        onAttempt: @escaping () -> Void
    ) -> some View {
        interactiveDismissDisabled(isBlocked)
            .background {
                DismissAttemptObserver(onAttempt: onAttempt)
                    .frame(width: 0, height: 0)
                    .accessibilityHidden(true)
            }
    }
}

// SwiftUI has no callback for a blocked swipe, so this bridges to UIKit.
// An invisible view controller finds the sheet's UIPresentationController
// and puts a proxy in front of SwiftUI's own delegate: the proxy handles
// `presentationControllerDidAttemptToDismiss` and forwards every other
// delegate call to SwiftUI, so its dismiss bookkeeping keeps working.
private struct DismissAttemptObserver: UIViewControllerRepresentable {
    let onAttempt: () -> Void

    func makeUIViewController(context: Context) -> ObserverViewController {
        ObserverViewController(onAttempt: onAttempt)
    }

    func updateUIViewController(_ controller: ObserverViewController, context: Context) {
        controller.proxy.onAttempt = onAttempt
    }

    final class ObserverViewController: UIViewController {
        let proxy: DismissAttemptProxy

        init(onAttempt: @escaping () -> Void) {
            proxy = DismissAttemptProxy(onAttempt: onAttempt)
            super.init(nibName: nil, bundle: nil)
        }

        required init?(coder: NSCoder) {
            nil
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            var root: UIViewController = self
            while let parent = root.parent {
                root = parent
            }
            guard let presentationController = root.presentationController else {
                return
            }
            if presentationController.delegate !== proxy {
                proxy.original = presentationController.delegate
                presentationController.delegate = proxy
            }
        }
    }

    final class DismissAttemptProxy: NSObject, UIAdaptivePresentationControllerDelegate {
        var onAttempt: () -> Void
        // Read from the nonisolated `NSObject` overrides below. It is only written on the main actor, before the proxy becomes the delegate.
        nonisolated(unsafe) weak var original: (any UIAdaptivePresentationControllerDelegate)?

        init(onAttempt: @escaping () -> Void) {
            self.onAttempt = onAttempt
        }

        func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
            onAttempt()
            original?.presentationControllerDidAttemptToDismiss?(presentationController)
        }

        override func responds(to aSelector: Selector!) -> Bool {
            if super.responds(to: aSelector) {
                return true
            }
            return original?.responds(to: aSelector) ?? false
        }

        override func forwardingTarget(for aSelector: Selector!) -> Any? {
            if let original, original.responds(to: aSelector) {
                return original
            }
            return super.forwardingTarget(for: aSelector)
        }
    }
}
