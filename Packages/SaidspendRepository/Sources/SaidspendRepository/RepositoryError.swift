import SaidspendModels

public enum RepositoryError: Error, Equatable, Sendable {
    case incompleteDraft(missing: Set<ExpenseDraft.Field>)
    case notFound
    case builtInCategoryCannotBeChanged
}
