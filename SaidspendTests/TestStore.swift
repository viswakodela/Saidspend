import SwiftData
@testable import Saidspend

/// A fresh in-memory store for one test. Holds the container so it stays alive.
struct TestStore {
    let container: ModelContainer
    var context: ModelContext { container.mainContext }
    var categories: CategoryStore { CategoryStore(context: context) }

    init() throws {
        container = try ModelContainerFactory.make(inMemory: true)
    }

    /// Reads back through a separate context, so values come from the store
    /// and not from objects still held in memory.
    func freshFetch<T: PersistentModel>(_ descriptor: FetchDescriptor<T> = FetchDescriptor<T>()) throws -> [T] {
        try ModelContext(container).fetch(descriptor)
    }
}
