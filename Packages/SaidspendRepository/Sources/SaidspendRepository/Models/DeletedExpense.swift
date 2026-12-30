import Foundation

/// What one delete removed, so Undo can bring it all back.
public enum DeletedExpense: Identifiable, Hashable, Sendable {
    case one(Expense)
    case thisAndLater(DeletedRepeatingExpense)

    public var id: UUID {
        switch self {
        case let .one(expense):
            expense.id
        case let .thisAndLater(deleted):
            deleted.repeatingExpense.id
        }
    }

    /// True when the delete removed this expense, alone or with later ones.
    public func contains(_ id: Expense.ID) -> Bool {
        switch self {
        case let .one(expense):
            expense.id == id
        case let .thisAndLater(deleted):
            deleted.expenses.contains { $0.id == id }
        }
    }
}
