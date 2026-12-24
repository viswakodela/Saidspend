import Foundation

/// What's picked in the month pills on All expenses.
enum MonthChoice: Hashable {
    case all
    /// One month, by the moment it starts.
    case month(Date)
}
