#if DEBUG
import MobileDesignSystem
import SaidspendRepository
import SaidspendShared
import SwiftUI

// Wraps a preview in a fresh in-memory store, optionally filled with
// SampleData, and injects it the same way SaidspendApp does. It also injects
// the ExpenseDeletionState that each window has. The store is built in
// `.task` because creating and seeding it is async.
struct PreviewStoreView<Content: View>: View {
    var sampleData: Bool = true
    @ViewBuilder var content: () -> Content

    @State private var repositories: Repositories?

    var body: some View {
        Group {
            if let repositories {
                content()
                    .environment(repositories)
                    .environment(ExpenseDeletionState(expenses: repositories.expenses))
            } else {
                ProgressView()
            }
        }
        .task {
            DesignSystem.registerFonts()
            do {
                let store: Repositories = try await Repositories.inMemory()
                if sampleData {
                    try await SampleData.seed(into: store)
                }
                repositories = store
            } catch {
                assertionFailure("Couldn't build the preview store: \(error)")
            }
        }
    }
}
#endif
