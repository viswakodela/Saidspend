import SaidspendRepository

extension [ExpenseCategory] {
    /// The list with a new category in its place, which is before Other.
    public func adding(_ category: ExpenseCategory) -> [ExpenseCategory] {
        (self + [category]).sorted { $0.sortOrder < $1.sortOrder }
    }
}
