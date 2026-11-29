import Foundation
import SwiftData

/// Version 1 of the stored data. When a model changes, add `SchemaV2` and a
/// migration stage instead of editing these types in place.
nonisolated enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] { [Expense.self, Category.self] }
}

nonisolated enum SaidspendMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

enum ModelContainerFactory {
    /// The app's container. iCloud sync is off for now (`cloudKitDatabase: .none`).
    /// The models already follow CloudKit's rules, so turning it on later is
    /// a configuration change plus the iCloud capability.
    static func make(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, migrationPlan: SaidspendMigrationPlan.self, configurations: configuration)
    }
}
