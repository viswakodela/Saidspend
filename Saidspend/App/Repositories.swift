import SaidspendRepository
import SwiftUI

// The store, as screens see it: only the SaidspendRepository protocols.
// SaidspendApp creates one and injects it with `.environment(repositories)`;
// screens read it with `@Environment(Repositories.self)`.
//
// It's @Observable only because SwiftUI's inject-by-type environment requires
// that. Nothing in it changes. If a screen reads it without it being injected,
// SwiftUI stops with an error naming the missing type.
@Observable
final class Repositories {
    let expenses: any ExpenseRepository
    let categories: any CategoryRepository
    let changes: any StoreChanges

    init(
        expenses: any ExpenseRepository,
        categories: any CategoryRepository,
        changes: any StoreChanges
    ) {
        self.expenses = expenses
        self.categories = categories
        self.changes = changes
    }
}
