import Foundation
import SwiftData

// The stored data as it was before expenses could repeat. A database made then
// is recognised by these exact models, so they must never change. The current
// models are in `Entities/`.
enum SchemaV1: VersionedSchema {
    static let versionIdentifier: Schema.Version = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] {
        [ExpenseEntity.self, CategoryEntity.self]
    }

    @Model
    final class ExpenseEntity {
        var id: UUID = UUID()
        var title: String = ""
        var amount: Decimal = 0
        var currencyCode: String = ""
        var place: String = ""
        var date: Date = Date.now
        var notes: String = ""
        var sourceRawValue: String = "manual"
        var spokenText: String?
        var createdAt: Date = Date.now
        var updatedAt: Date?
        var category: CategoryEntity?

        init() {}
    }

    @Model
    final class CategoryEntity {
        var id: UUID = UUID()
        var name: String = ""
        var symbolName: String = "tag"
        var sortOrder: Int = 0
        var builtInKey: String?
        var createdAt: Date = Date.now

        @Relationship(deleteRule: .nullify, inverse: \ExpenseEntity.category)
        var expenses: [ExpenseEntity]? = []

        init() {}
    }
}
