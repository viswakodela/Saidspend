import Foundation

/// How far back All has loaded. It changes with each month that's added and each new filter.
struct LoadedMonths: Hashable {
    let filter: ExpenseFilter
    /// The start of the oldest month loaded so far.
    let start: Date
    /// Whether there may be older expenses to load.
    let hasMore: Bool
}
