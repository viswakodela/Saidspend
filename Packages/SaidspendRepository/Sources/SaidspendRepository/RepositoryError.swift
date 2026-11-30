public enum RepositoryError: Error, Equatable, Sendable {
    case incompleteDraft(missing: Set<ExpenseDraft.Field>)
    case notFound
    case emptyCategoryName
    case duplicateCategoryName
    case builtInCategoryCannotBeChanged
}
