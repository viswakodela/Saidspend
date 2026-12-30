#if DEBUG
import SaidspendRepository
import SaidspendShared
import SaidspendStoreSwiftData

extension Repositories {
    /// An empty in-memory store with the default categories, for previews and tests.
    public static func inMemory() async throws -> Repositories {
        let store: SwiftDataStore = try SwiftDataStore.make(.inMemory)
        try await store.seedDefaults()
        return Repositories(
            expenses: store,
            categories: store,
            changes: store
        )
    }
}
#endif
