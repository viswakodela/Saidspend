import Foundation

/// A category an expense is filed under: one of the nine built-in defaults
/// (Groceries, Transport, … Other) or one the user created.
public struct ExpenseCategory: Identifiable, Sendable, Hashable {
    public let id: UUID
    public var name: String
    public var symbolName: String
    public var sortOrder: Int
    /// Which of the nine defaults this is, such as `.groceries`, or nil for a category
    /// the user created. Built-ins are recognised by this key, never by their name.
    public var builtIn: BuiltInCategory?

    /// True for the nine defaults, which can't be renamed or deleted.
    public var isBuiltIn: Bool {
        builtIn != nil
    }

    /// True only for the built-in Other category: where expenses with no category go,
    /// and where a deleted category's expenses move. It always sorts last.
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
