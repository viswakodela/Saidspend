import SwiftData

// When an entity changes, add SchemaV2 and a migration stage instead of editing V1.
enum SchemaV1: VersionedSchema {
    static let versionIdentifier: Schema.Version = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] {
        [ExpenseEntity.self, CategoryEntity.self]
    }
}

enum SaidspendMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self]
    }
    static var stages: [MigrationStage] {
        []
    }
}
