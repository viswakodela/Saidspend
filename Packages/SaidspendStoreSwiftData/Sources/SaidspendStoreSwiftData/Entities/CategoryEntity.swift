import Foundation
import SwiftData
import SaidspendRepository

@Model
final class CategoryEntity {
    var id: UUID = UUID()
    var name: String = ""
    var symbolName: String = "tag"
    var sortOrder: Int = 0
    // The raw value of the `BuiltInCategory` this is ("groceries", "other"…),
    // or nil for a category the user created. It's stored as a String, not the
    // enum, so a key from a newer app version still loads on an older one.
    // It identifies a built-in across devices, so copies seeded on two devices
    // can be merged after iCloud sync.
    var builtInKey: String?
    var createdAt: Date = Date.now

    // The store moves expenses to Other before deleting a category.
    @Relationship(deleteRule: .nullify, inverse: \ExpenseEntity.category)
    var expenses: [ExpenseEntity]? = []

    @Relationship(deleteRule: .nullify, inverse: \RepeatingExpenseEntity.category)
    var repeatingExpenses: [RepeatingExpenseEntity]? = []

    init(
        id: UUID = UUID(),
        name: String,
        symbolName: String,
        sortOrder: Int,
        builtIn: BuiltInCategory? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.sortOrder = sortOrder
        self.builtInKey = builtIn?.rawValue
        self.createdAt = createdAt
    }

    convenience init(_ builtIn: BuiltInCategory) {
        self.init(
            name: builtIn.name,
            symbolName: builtIn.symbolName,
            sortOrder: builtIn.sortOrder,
            builtIn: builtIn
        )
    }

    var builtIn: BuiltInCategory? {
        builtInKey.flatMap(BuiltInCategory.init(rawValue:))
    }

    var isBuiltIn: Bool {
        builtInKey != nil
    }

    var isOther: Bool {
        builtIn == .other
    }
}
