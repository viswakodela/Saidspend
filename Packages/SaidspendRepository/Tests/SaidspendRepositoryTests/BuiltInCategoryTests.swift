import Foundation
import Testing
import SaidspendRepository

@Suite("Built-in categories")
struct BuiltInCategoryTests {
    @Test("Nine defaults in the spec's order, Other last")
    func order() {
        let names: [String] = BuiltInCategory.allCases.sorted {
            $0.sortOrder < $1.sortOrder
        }.map(\.name)
        #expect(names == [
            "Food & Dining",
            "Groceries",
            "Transport",
            "Shopping",
            "Bills & Utilities",
            "Entertainment",
            "Health",
            "Travel",
            "Other",
        ])
    }
}
