import SwiftUI

extension View {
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
