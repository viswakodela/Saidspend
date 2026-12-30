import Foundation

/// Texts that more than one module shows. The names Xcode generates from a String Catalog
/// are private to their package, so this makes them public.
public enum CommonStrings {
    /// "Today".
    public static var expenseDayToday: LocalizedStringResource {
        .expenseDayToday
    }
}
