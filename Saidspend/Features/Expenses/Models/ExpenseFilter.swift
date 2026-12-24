import Foundation
import SaidspendRepository

/// What All expenses is narrowed down to: a month or a search, and maybe one category.
struct ExpenseFilter: Hashable {
    /// A search looks through all months, so it leaves this out.
    var month: MonthChoice
    /// What to search for, without spaces around it. Empty when there's no search.
    var searchQuery: String = ""
    /// The only category to show, or nil for all of them.
    var categoryID: ExpenseCategory.ID?

    /// Whether All is picked and there's no search.
    var showsAllMonths: Bool {
        month == .all && searchQuery.isEmpty
    }
}
