/// The rules a category name can break.
public enum CategoryNameErrorType: Error, Equatable, Sendable {
    case emptyCategoryName
    /// Only symbols or emoji, such as "!!!".
    case categoryNameWithoutLetters
    case categoryNameTooLong
    case duplicateCategoryName
}
