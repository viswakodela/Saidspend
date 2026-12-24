import Foundation
import SwiftData
import SaidspendRepository

// The store runs on its own actor, so only one caller at a time can touch
// the database or the list of listeners. That's why `listeners` needs no lock.
@ModelActor
public actor SwiftDataStore {
    private var listeners: [UUID: AsyncStream<Set<StoreChange>>.Continuation] = [:]

    static let duplicateWindow: TimeInterval = 5 * 60
}

// MARK: - Creating

extension SwiftDataStore {
    public enum Storage: Sendable {
        case local
        case inMemory
        // Its own database file, so fake expenses never mix with the real ones.
        case fakeExpenses
    }

    public static func make(_ storage: Storage) throws -> SwiftDataStore {
        let schema: Schema = Schema(versionedSchema: SchemaV1.self)
        let configuration: ModelConfiguration = switch storage {
        case .local:
            ModelConfiguration(
                "Saidspend",
                schema: schema,
                cloudKitDatabase: .none
            )
        case .fakeExpenses:
            ModelConfiguration(
                "SaidspendFakeExpenses",
                schema: schema,
                cloudKitDatabase: .none
            )
        case .inMemory:
            ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: true,
                cloudKitDatabase: .none
            )
        }
        let container: ModelContainer = try ModelContainer(
            for: schema,
            migrationPlan: SaidspendMigrationPlan.self,
            configurations: configuration
        )
        return SwiftDataStore(modelContainer: container)
    }

    // Where the database file lives on disk, or nil for an in-memory store.
    public nonisolated var storeURL: URL? {
        guard let configuration = modelContainer.configurations.first,
              !configuration.isStoredInMemoryOnly else {
            return nil
        }
        return configuration.url
    }
}

// MARK: - StoreChanges

// Each listener is the sending end (`Continuation`) of one screen's stream,
// kept under an ID so it can be removed when that screen stops listening.
extension SwiftDataStore: StoreChanges {
    public func changes() -> AsyncStream<Set<StoreChange>> {
        let id: UUID = UUID()
        return AsyncStream { continuation in
            listeners[id] = continuation
            continuation.onTermination = { _ in
                Task {
                    await self.removeListener(id)
                }
            }
        }
    }

    // Saves continuations in listeners, then tells every listener what the save changed, in one value.
    func commit(_ changes: StoreChange...) throws {
        guard modelContext.hasChanges else {
            return
        }
        try modelContext.save()
        let changed: Set<StoreChange> = Set(changes)
        for listener in listeners.values {
            listener.yield(changed)
        }
    }

    private func removeListener(_ id: UUID) {
        listeners[id] = nil
    }
}
