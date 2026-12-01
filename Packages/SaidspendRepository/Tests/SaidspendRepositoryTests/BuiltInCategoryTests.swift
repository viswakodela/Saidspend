import Foundation
import Testing
import SaidspendRepository

@Suite("Built-in categories")
struct BuiltInCategoryTests {
    @Test
    func sortedBySortOrder_listsNineDefaultsWithOtherLast() {
        // Given
        let sut: [BuiltInCategory] = makeSUT()

        // When
        let names: [String] = sut.sorted { $0.sortOrder < $1.sortOrder }.map(\.name)

        // Then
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

    // MARK: - Helpers

    private func makeSUT() -> [BuiltInCategory] {
        BuiltInCategory.allCases
    }
}
