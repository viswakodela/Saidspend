import SwiftUI

extension View {
    /// Side margins on iPhone, and a centred column that stays easy to read on iPad.
    public func readableWidth() -> some View {
        frame(maxWidth: 480)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity)
    }
}
