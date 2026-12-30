import Foundation
import Testing
@testable import CoreNavigation

@Suite("Router")
struct RouterTests {
    // MARK: - Going back

    @Test
    func popToRoot_closesEveryPushedScreen() {
        // Given
        let sut: Router = Router()
        sut.homePath = [.settings, .categories]

        // When
        sut.popToRoot()

        // Then
        #expect(sut.homePath.isEmpty)
    }

    // MARK: - Which list shows the Undo message

    @Test(arguments: [
        ([], nil),
        ([.allExpenses], .allExpenses),
        ([.settings, .repeatingExpenses], .repeatingExpenses),
    ] as [([HomeRoute], HomeRoute?)])
    func isOnTop_isTrueForOnlyOneList(path: [HomeRoute], listInFront: HomeRoute?) {
        // Given
        let sut: Router = Router()
        let lists: [HomeRoute?] = [nil, .allExpenses, .repeatingExpenses]

        // When
        sut.homePath = path

        // Then
        #expect(lists.filter(sut.isOnTop) == [listInFront])
    }

    @Test(arguments: [
        [.expense(id: UUID())],
        [.allExpenses, .expense(id: UUID())],
        [.settings, .repeatingExpenses, .expense(id: UUID())],
        [.settings],
    ] as [[HomeRoute]])
    func isOnTop_isFalseForEveryList_whenAnotherScreenIsInFront(path: [HomeRoute]) {
        // Given
        let sut: Router = Router()
        let lists: [HomeRoute?] = [nil, .allExpenses, .repeatingExpenses]

        // When
        sut.homePath = path

        // Then
        #expect(lists.filter(sut.isOnTop).isEmpty)
    }

    // MARK: - Leaving a list

    @Test
    func leavesExpenseList_isTrue_whenTheListCloses() {
        // Given
        let sut: Router = Router()
        sut.homePath = [.settings, .repeatingExpenses]

        // Then
        #expect(sut.leavesExpenseList(goingTo: [.settings]))
        #expect(sut.leavesExpenseList(goingTo: []))
    }

    @Test
    func leavesExpenseList_isFalse_whenAnExpenseClosesAndTheListStays() {
        // Given
        let sut: Router = Router()
        let expense: HomeRoute = .expense(id: UUID())

        // Then
        sut.homePath = [.allExpenses, expense]
        #expect(!sut.leavesExpenseList(goingTo: [.allExpenses]))
        sut.homePath = [expense]
        #expect(!sut.leavesExpenseList(goingTo: []))
    }
}
