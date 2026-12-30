import SaidspendModels

public enum RepositoryError: Error, Equatable, Sendable {
    case incompleteDraft(missing: Set<ExpenseDraft.Field>)
    case notFound
    case emptyCategoryName
    /// Only symbols or emoji, such as "!!!".
    case categoryNameWithoutLetters
    case categoryNameTooLong
    case duplicateCategoryName
    case builtInCategoryCannotBeChanged
}
