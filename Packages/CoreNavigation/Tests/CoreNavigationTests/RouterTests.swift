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
}
