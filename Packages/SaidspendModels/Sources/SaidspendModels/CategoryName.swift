import Foundation

/// A category name as the user typed it, with the rules it has to follow. The store and the
/// New Category sheet both check names here, so they always agree.
public struct CategoryName: Sendable, Hashable {
    public static let maximumLength: Int = 30

    /// The name to save: no spaces at the ends, and one space between words.
    public let text: String

    /// Two names with the same key count as the same name. "Food & Dining", "food and dining"
    /// and "FOOD  &  DINING" all give "food and dining".
    private let comparisonKey: String

    public init(_ typedName: String) {
        text = Self.singleSpaced(typedName)
        comparisonKey = Self.singleSpaced(
            text
                .folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
                .replacingOccurrences(of: "&", with: " and ")
        )
    }

    public func matches(_ other: CategoryName) -> Bool {
        comparisonKey == other.comparisonKey
    }

    /// Throws the first rule the name breaks. `existingNames` are the names already in use;
    /// leave out the category's own name when renaming it.
    public func validate(against existingNames: [String]) throws {
        guard !text.isEmpty else {
            throw CategoryNameErrorType.emptyCategoryName
        }
        guard text.contains(where: { $0.isLetter || $0.isNumber }) else {
            throw CategoryNameErrorType.categoryNameWithoutLetters
        }
        guard text.count <= Self.maximumLength else {
            throw CategoryNameErrorType.categoryNameTooLong
        }
        guard !existingNames.contains(where: { matches(CategoryName($0)) }) else {
            throw CategoryNameErrorType.duplicateCategoryName
        }
    }

    private static func singleSpaced(_ name: String) -> String {
        name
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }
}
