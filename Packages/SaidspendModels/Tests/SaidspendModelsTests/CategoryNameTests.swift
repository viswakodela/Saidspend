import Foundation
import Testing
import SaidspendModels

@Suite("Category name")
struct CategoryNameTests {
    // MARK: - Cleaning up

    @Test(arguments: ["Pet care", "  Pet care  ", "Pet   care", "Pet\ncare"])
    func text_hasSingleSpacesAndNoneAtTheEnds(typedName: String) {
        // When
        let sut: CategoryName = makeSUT(typedName)

        // Then
        #expect(sut.text == "Pet care")
    }

    @Test
    func text_keepsCapitalsAccentsAndAmpersand() {
        // When
        let sut: CategoryName = makeSUT("Café & Bar")

        // Then
        #expect(sut.text == "Café & Bar")
    }

    // MARK: - Same name

    @Test(arguments: ["cafe & bar", "CAFÉ & BAR", "Café and Bar", "Café&Bar", " café  &  bar "])
    func matches_isTrue_whenOnlyCapitalsAccentsSpacesOrAmpersandDiffer(other: String) {
        // Given
        let sut: CategoryName = makeSUT("Café & Bar")

        // When
        let isMatch: Bool = sut.matches(CategoryName(other))

        // Then
        #expect(isMatch)
    }

    @Test(arguments: ["Café", "Café Bar", "Cafés & Bars"])
    func matches_isFalse_whenTheWordsDiffer(other: String) {
        // Given
        let sut: CategoryName = makeSUT("Café & Bar")

        // When
        let isMatch: Bool = sut.matches(CategoryName(other))

        // Then
        #expect(!isMatch)
    }

    // MARK: - Rules

    @Test(arguments: ["Gym", "7", "Café 🐶", "ペット", String(repeating: "a", count: 30)])
    func validate_passes_whenNameFollowsTheRules(typedName: String) throws {
        // Given
        let sut: CategoryName = makeSUT(typedName)

        // When / Then
        try sut.validate(against: ["Groceries"])
    }

    @Test(arguments: ["", "   ", "\n"])
    func validate_throws_whenNameIsEmpty(typedName: String) {
        // Given
        let sut: CategoryName = makeSUT(typedName)

        // When / Then
        #expect(throws: CategoryNameErrorType.emptyCategoryName) {
            try sut.validate(against: [])
        }
    }

    @Test(arguments: ["!!!", "&", "🐶"])
    func validate_throws_whenNameHasNoLetterOrNumber(typedName: String) {
        // Given
        let sut: CategoryName = makeSUT(typedName)

        // When / Then
        #expect(throws: CategoryNameErrorType.categoryNameWithoutLetters) {
            try sut.validate(against: [])
        }
    }

    @Test
    func validate_throws_whenNameIsTooLong() {
        // Given
        let sut: CategoryName = makeSUT(String(repeating: "a", count: 31))

        // When / Then
        #expect(throws: CategoryNameErrorType.categoryNameTooLong) {
            try sut.validate(against: [])
        }
    }

    @Test
    func validate_throws_whenNameIsInUse() {
        // Given
        let sut: CategoryName = makeSUT("food and dining")

        // When / Then
        #expect(throws: CategoryNameErrorType.duplicateCategoryName) {
            try sut.validate(against: ["Groceries", "Food & Dining"])
        }
    }

    // MARK: - Helpers

    private func makeSUT(_ typedName: String) -> CategoryName {
        CategoryName(typedName)
    }
}
