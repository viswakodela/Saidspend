import SwiftUI

extension View {
    /// Calls `action` as the scroll view inside moves. Needs iOS 18; before that it never calls it.
    @ViewBuilder
    func onScrollDistanceChange(_ action: @escaping (ScrollDistance) -> Void) -> some View {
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

    /// iOS 26's soft blur behind the clock, with no bar. Before iOS 26 nothing changes.
    @ViewBuilder
    func softTopScrollEdge() -> some View {
        if #available(iOS 26, *) {
            scrollEdgeEffectStyle(.soft, for: .top)
        } else {
            self
        }
    }
}
