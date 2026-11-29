import Foundation
import SwiftData

/// A spending category: one of the built-ins (Food & Dining … Other) or one the
/// user created.
@Model
final class Category {
    var id: UUID = UUID()
    var name: String = ""

    /// SF Symbol shown next to the category.
    var symbolName: String = "tag"

    /// Order in lists. Built-ins use their fixed order; custom categories come
    /// after them, and Other always sorts last.
    var sortOrder: Int = 0

    /// Set for built-in categories (`BuiltInCategory.rawValue`), `nil` for
    /// custom ones. This key, not the name, identifies a built-in, so seeding
    /// on two devices can be merged after iCloud sync.
    var builtInKey: String?

    var createdAt: Date = Date.now

    /// Deleting a category nullifies this link. `CategoryStore.delete(_:)`
    /// moves the expenses to Other first, so nothing is left without one.
    @Relationship(deleteRule: .nullify, inverse: \Expense.category)
    var expenses: [Expense]? = []

    var builtIn: BuiltInCategory? {
        builtInKey.flatMap(BuiltInCategory.init(rawValue:))
    }

    var isBuiltIn: Bool { builtInKey != nil }
    var isOther: Bool { builtIn == .other }

    init(name: String, symbolName: String = "tag", sortOrder: Int = 0, builtIn: BuiltInCategory? = nil) {
        self.name = name
        self.symbolName = symbolName
        self.sortOrder = sortOrder
        self.builtInKey = builtIn?.rawValue
        self.createdAt = .now
    }
}

/// The default categories every user starts with (docs/PRODUCT.md).
enum BuiltInCategory: String, CaseIterable, Sendable {
    case foodAndDining
    case groceries
    case transport
    case shopping
    case billsAndUtilities
    case entertainment
    case health
    case travel
    case other

    var name: String {
        switch self {
        case .foodAndDining: String(localized: "Food & Dining")
        case .groceries: String(localized: "Groceries")
        case .transport: String(localized: "Transport")
        case .shopping: String(localized: "Shopping")
        case .billsAndUtilities: String(localized: "Bills & Utilities")
        case .entertainment: String(localized: "Entertainment")
        case .health: String(localized: "Health")
        case .travel: String(localized: "Travel")
        case .other: String(localized: "Other")
        }
    }

    var symbolName: String {
        switch self {
        case .foodAndDining: "fork.knife"
        case .groceries: "cart"
        case .transport: "car"
        case .shopping: "bag"
        case .billsAndUtilities: "doc.text"
        case .entertainment: "film"
        case .health: "heart"
        case .travel: "airplane"
        case .other: "square.grid.2x2"
        }
    }

    /// Other is pinned to the end, after any custom categories.
    var sortOrder: Int {
        self == .other ? Category.otherSortOrder : BuiltInCategory.allCases.firstIndex(of: self)!
    }
}

extension Category {
    static let otherSortOrder = 10_000
}
