import Foundation
import SaidspendModels
import SaidspendPreviews
import SaidspendRepository
import SaidspendTestSupport
import Testing
@testable import Saidspend

@MainActor
@Suite("Category form view model", .tags(.categories))
struct CategoryFormViewModelTests {
    // MARK: - Opening

    @Test
    func onViewAppear_startsWithATagAndNothingToCreate() async throws {
        // Given
        let sut: CategoryFormViewModel = try await makeSUT()

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.symbol == .tag)
        #expect(!sut.canSave)
        #expect(sut.nameError == nil)
        #expect(!sut.hasChanges)
    }

    // MARK: - Name

    @Test
    func name_canBeCreated_whenItsNew() async throws {
        // Given
        let sut: CategoryFormViewModel = try await makeSUT()
        await sut.onViewAppear()

        // When
        sut.name = "Gym"

        // Then
        #expect(sut.canSave)
        #expect(sut.nameError == nil)
        #expect(sut.hasChanges)
    }

    @Test
    func name_showsTheCategoryThatHasIt_whenInUse() async throws {
        // Given
        let sut: CategoryFormViewModel = try await makeSUT()
        await sut.onViewAppear()

        // When
        sut.name = "food and dining"

        // Then
        #expect(!sut.canSave)
        #expect(sut.nameError == String(localized: .newCategoryNameInUse("Food & Dining")))
    }

    @Test
    func name_showsAnError_whenItHasNoLetters() async throws {
        // Given
        let sut: CategoryFormViewModel = try await makeSUT()
        await sut.onViewAppear()

        // When
        sut.name = "!!!"

        // Then
        #expect(!sut.canSave)
        #expect(sut.nameError == String(localized: .newCategoryNameWithoutLetters))
    }

    @Test
    func name_showsNoErrorAndCantBeCreated_whenOnlySpaces() async throws {
        // Given
        let sut: CategoryFormViewModel = try await makeSUT()
        await sut.onViewAppear()

        // When
        sut.name = "   "

        // Then
        #expect(!sut.canSave)
        #expect(sut.nameError == nil)
    }

    // MARK: - Symbol

    @Test
    func onUserDidSelectSymbol_picksIt() async throws {
        // Given
        let sut: CategoryFormViewModel = try await makeSUT()

        // When
        sut.onUserDidSelectSymbol(CategorySymbol.dumbbell.systemName)

        // Then
        #expect(sut.symbol == .dumbbell)
        #expect(sut.hasChanges)
    }

    // MARK: - Create

    @Test
    func onUserDidTapSave_storesTheCategory() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: CategoryFormViewModel = CategoryFormViewModel(repositories: repositories)
        await sut.onViewAppear()
        sut.name = " Gym "
        sut.onUserDidSelectSymbol(CategorySymbol.dumbbell.systemName)

        // When
        let created: ExpenseCategory? = await sut.onUserDidTapSave()

        // Then
        let stored: [ExpenseCategory] = try await repositories.categories.categories()
        #expect(created?.name == "Gym")
        #expect(created?.symbolName == "dumbbell")
        #expect(stored.contains { $0.id == created?.id })
    }

    @Test
    func onUserDidTapSave_storesNothing_whenNameIsInUse() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: CategoryFormViewModel = CategoryFormViewModel(repositories: repositories)
        await sut.onViewAppear()
        sut.name = "groceries"

        // When
        let created: ExpenseCategory? = await sut.onUserDidTapSave()

        // Then
        #expect(created == nil)
        #expect(try await repositories.categories.categories().count == BuiltInCategory.allCases.count)
    }

    @Test
    func onUserDidTapSave_showsAnError_whenTheStoreRefuses() async throws {
        // Given: the name is taken after the sheet read the list.
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: CategoryFormViewModel = CategoryFormViewModel(repositories: repositories)
        await sut.onViewAppear()
        sut.name = "Gym"
        try await repositories.categories.createCategory(name: "Gym", symbolName: "tag")

        // When
        let created: ExpenseCategory? = await sut.onUserDidTapSave()

        // Then
        #expect(created == nil)
        #expect(sut.isShowingSaveError)
    }

    // MARK: - Editing

    @Test
    func onViewAppear_startsWithTheCategoryAndNothingToSave_whenEditing() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: CategoryFormViewModel = try await makeSUT(editing: "Pets", in: repositories)

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.isEditing)
        #expect(sut.name == "Pets")
        #expect(sut.symbol == .pawPrint)
        #expect(sut.nameError == nil)
        #expect(!sut.hasChanges)
        #expect(!sut.canSave)
    }

    @Test
    func name_canChangeItsCapitals_whenEditing() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: CategoryFormViewModel = try await makeSUT(editing: "Pets", in: repositories)
        await sut.onViewAppear()

        // When
        sut.name = "PETS"

        // Then
        #expect(sut.canSave)
        #expect(sut.nameError == nil)
    }

    @Test
    func name_showsAnError_whenEditingToOneInUse() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: CategoryFormViewModel = try await makeSUT(editing: "Pets", in: repositories)
        await sut.onViewAppear()

        // When
        sut.name = "travel"

        // Then
        #expect(!sut.canSave)
        #expect(sut.nameError == String(localized: .newCategoryNameInUse("Travel")))
    }

    @Test
    func onUserDidTapSave_changesTheNameAndSymbol_whenEditing() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: CategoryFormViewModel = try await makeSUT(editing: "Pets", in: repositories)
        await sut.onViewAppear()
        sut.name = "Garden"
        sut.onUserDidSelectSymbol(CategorySymbol.leaf.systemName)

        // When
        let saved: ExpenseCategory? = await sut.onUserDidTapSave()

        // Then
        let yours: [ExpenseCategory] = try await repositories.categories.categories().filter { !$0.isBuiltIn }
        #expect(yours.map(\.id) == [saved?.id])
        #expect(yours.map(\.name) == ["Garden"])
        #expect(yours.map(\.symbolName) == ["leaf"])
    }

    // MARK: - Closing

    @Test
    func onUserDidAttemptDismiss_asksBeforeDiscarding() async throws {
        // Given
        let sut: CategoryFormViewModel = try await makeSUT()

        // When
        sut.onUserDidAttemptDismiss()

        // Then
        #expect(sut.isConfirmingDiscard)
    }

    // MARK: - Helpers

    private func makeSUT() async throws -> CategoryFormViewModel {
        CategoryFormViewModel(repositories: try await Repositories.inMemory())
    }

    private func makeSUT(editing name: String, in repositories: Repositories) async throws -> CategoryFormViewModel {
        let category: ExpenseCategory = try await repositories.categories.createCategory(
            name: name,
            symbolName: CategorySymbol.pawPrint.systemName
        )
        return CategoryFormViewModel(repositories: repositories, category: category)
    }
}
