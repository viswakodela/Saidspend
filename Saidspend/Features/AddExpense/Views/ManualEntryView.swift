import MobileDesignSystem
import SwiftUI

// Reads the store from the environment and hands it to ManualEntryContentView.
struct ManualEntryView: View {
    @Environment(Repositories.self) private var repositories

    var body: some View {
        ManualEntryContentView(repositories: repositories)
    }
}

#Preview {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .full) {
                ManualEntryView()
            }
    }
}
