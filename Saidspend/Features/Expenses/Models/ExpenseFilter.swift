import Foundation
import SaidspendRepository

/// What All expenses is narrowed down to: a search, one category, both or neither.
struct ExpenseFilter: Hashable {
    /// What to search for, without spaces around it. Empty when there's no search.
    var searchQuery: String = ""
    /// The only category to show, or nil for all of them.
    var categoryID: ExpenseCategory.ID?
}
