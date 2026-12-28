import SwiftData

// When an entity changes, copy the current models into a new file like
// `SchemaV1.swift`, then add the next version and a migration stage here.
enum SchemaV2: VersionedSchema {
    static let versionIdentifier: Schema.Version = Schema.Version(2, 0, 0)
    static var models: [any PersistentModel.Type] {
        [
            ExpenseEntity.self,
            CategoryEntity.self,
            RepeatingExpenseEntity.self,
        ]
    }
}

enum SaidspendMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self, SchemaV2.self]
    }
    static var stages: [MigrationStage] {
        [.lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self)]
    }
}
