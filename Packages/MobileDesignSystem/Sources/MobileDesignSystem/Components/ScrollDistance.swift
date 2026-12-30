import SwiftUI

/// How far a list is scrolled: 0 at the top, `end` at the bottom.
public struct ScrollDistance: Equatable, Sendable {
    public let current: CGFloat
    public let end: CGFloat

    public init(
        current: CGFloat,
        end: CGFloat
    ) {
        self.current = current
        self.end = end
    }
}

extension View {
    /// Calls `action` as the scroll view inside moves. Needs iOS 18; before that it never calls it.
    @ViewBuilder
    public func onScrollDistanceChange(_ action: @escaping (ScrollDistance) -> Void) -> some View {
        if #available(iOS 18, *) {
            onScrollGeometryChange(for: ScrollDistance.self) { geometry in
                // `containerSize` already leaves out the insets.
                ScrollDistance(
                    current: geometry.contentOffset.y + geometry.contentInsets.top,
                    end: geometry.contentSize.height - geometry.containerSize.height
                )
            } action: { _, distance in
                action(distance)
            }
        } else {
            self
        }
    }
}
