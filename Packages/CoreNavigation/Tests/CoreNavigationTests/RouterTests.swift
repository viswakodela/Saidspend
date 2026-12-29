import SwiftUI
import Testing
@testable import CoreNavigation

@Suite("Router")
struct RouterTests {
    @Test
    func popToRoot_closesEveryPushedScreen() {
        // Given
        let sut: Router = Router()
        sut.path.append(HomeRoute.settings)
        sut.path.append(HomeRoute.categories)

        // When
        sut.popToRoot()

        // Then
        #expect(sut.path.isEmpty)
    }
}
