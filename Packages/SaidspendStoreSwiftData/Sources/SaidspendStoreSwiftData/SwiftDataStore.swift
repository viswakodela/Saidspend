import Foundation
import SwiftData
import SaidspendRepository

@ModelActor
public actor SwiftDataStore {
    let broadcaster: ChangeBroadcaster = ChangeBroadcaster()

    static let duplicateWindow: TimeInterval = 5 * 60
}

// MARK: - Creating

extension SwiftDataStore {
    public enum Storage: Sendable {
        case local
        case inMemory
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

extension SwiftDataStore: StoreChanges {
    public nonisolated func changes() -> AsyncStream<StoreChange> {
        broadcaster.stream()
    }

    func commit(_ changes: StoreChange...) throws {
        guard modelContext.hasChanges else {
            return
        }
        try modelContext.save()
        for change in changes {
            broadcaster.send(change)
        }
    }
}
