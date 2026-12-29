import Observation
import SaidspendRepository

// The store, as screens see it: only the SaidspendRepository protocols.
// SaidspendApp creates one and injects it with `.environment(repositories)`;
// screens read it with `@Environment(Repositories.self)`.
//
// It's @Observable only because SwiftUI's inject-by-type environment requires
// that. Nothing in it changes. If a screen reads it without it being injected,
// SwiftUI stops with an error naming the missing type.
@Observable
public final class Repositories {
    public let expenses: any ExpenseRepository
    public let categories: any CategoryRepository
    public let changes: any StoreChanges

    public init(
        expenses: any ExpenseRepository,
        categories: any CategoryRepository,
        changes: any StoreChanges
    ) {
        self.expenses = expenses
        self.categories = categories
        self.changes = changes
    }
}
