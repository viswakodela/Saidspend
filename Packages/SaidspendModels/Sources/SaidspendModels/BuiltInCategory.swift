import Foundation

/// The nine categories every user starts with. The raw value is the fixed key the
/// store saves to recognise each one; `other` is the catch-all.
public enum BuiltInCategory: String, CaseIterable, Codable, Sendable {
    case foodAndDining
    case groceries
    case transport
    case shopping
    case billsAndUtilities
    case entertainment
    case health
    case travel
    case other

    public var name: String {
        switch self {
        case .foodAndDining:
            String(
                localized: "category.foodAndDining",
                defaultValue: "Food & Dining",
                bundle: .module
            )
        case .groceries:
            String(
                localized: "category.groceries",
                defaultValue: "Groceries",
                bundle: .module
            )
        case .transport:
            String(
                localized: "category.transport",
                defaultValue: "Transport",
                bundle: .module
            )
        case .shopping:
            String(
                localized: "category.shopping",
                defaultValue: "Shopping",
                bundle: .module
            )
        case .billsAndUtilities:
            String(
                localized: "category.billsAndUtilities",
                defaultValue: "Bills & Utilities",
                bundle: .module
            )
        case .entertainment:
            String(
                localized: "category.entertainment",
                defaultValue: "Entertainment",
                bundle: .module
            )
        case .health:
            String(
                localized: "category.health",
                defaultValue: "Health",
                bundle: .module
            )
        case .travel:
            String(
                localized: "category.travel",
                defaultValue: "Travel",
                bundle: .module
            )
        case .other:
            String(
                localized: "category.other",
                defaultValue: "Other",
                bundle: .module
            )
        }
    }

    public var symbolName: String {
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

    // Other sorts after any custom categories.
    public var sortOrder: Int {
        switch self {
        case .foodAndDining: 0
        case .groceries: 1
        case .transport: 2
        case .shopping: 3
        case .billsAndUtilities: 4
        case .entertainment: 5
        case .health: 6
        case .travel: 7
        case .other: Self.otherSortOrder
        }
    }

    public static let otherSortOrder: Int = 10_000
}
