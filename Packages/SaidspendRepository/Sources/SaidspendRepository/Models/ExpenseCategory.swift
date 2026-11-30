import Foundation

public struct ExpenseCategory: Identifiable, Sendable, Hashable {
    public let id: UUID
    public var name: String
    public var symbolName: String
    public var sortOrder: Int
    public var builtIn: BuiltInCategory?

    public var isBuiltIn: Bool {
        builtIn != nil
    }

    public var isOther: Bool {
        builtIn == .other
    }

    public init(
        id: UUID = UUID(),
        name: String,
        symbolName: String,
        sortOrder: Int,
        builtIn: BuiltInCategory? = nil
    ) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.sortOrder = sortOrder
        self.builtIn = builtIn
    }
}
