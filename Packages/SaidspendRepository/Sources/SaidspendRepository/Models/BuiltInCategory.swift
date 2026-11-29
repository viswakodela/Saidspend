import Foundation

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

    public static let otherSortOrder = 10_000
}
