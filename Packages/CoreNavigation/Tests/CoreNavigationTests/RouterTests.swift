import SwiftUI
import Testing
@testable import CoreNavigation

@Suite("Router")
struct RouterTests {
    @Test
    func popToRoot_closesEveryPushedScreen() {
        // Given
        let sut: Router = Router()
        sut.path.append("Settings")
        sut.path.append("Categories")

        // When
        sut.popToRoot()

        // Then
        #expect(sut.path.isEmpty)
    }
}
