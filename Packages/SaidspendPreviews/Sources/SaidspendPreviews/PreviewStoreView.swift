#if DEBUG
import MobileDesignSystem
import SaidspendRepository
import SwiftUI

// Wraps a preview in a fresh in-memory store, optionally filled with
// SampleData, and injects it the same way SaidspendApp does. The store is
// built in `.task` because creating and seeding it is async.
public struct PreviewStoreView<Content: View>: View {
    private let sampleData: Bool
    private let content: () -> Content

    @State private var repositories: Repositories?

    public init(
        sampleData: Bool = true,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.sampleData = sampleData
        self.content = content
    }

    public var body: some View {
        Group {
            if let repositories {
                content()
                    .environment(repositories)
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
