import MobileDesignSystem
import SaidspendPreviews
import SaidspendRepository
import SwiftUI

// Reads the store from the environment and hands it to ManualEntryContentView.
struct ManualEntryView: View {
    @Environment(Repositories.self) private var repositories

    var body: some View {
        ManualEntryContentView(repositories: repositories)
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .full) {
                ManualEntryView()
            }
    }
}
#endif
