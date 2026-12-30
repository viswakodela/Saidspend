import CoreNavigation
import CoreVoice
import Foundation
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import Testing
@testable import Saidspend

@MainActor
@Suite("Add expense sheet", .tags(.home))
struct AddExpenseSheetTests {
    @Test
    func onUserDidTapAddManually_opensManualEntry() async throws {
        // Given
        let sut: HomeViewModel = try await makeSUT(availability: .available)
        let router: Router = Router()

        // When
        sut.onUserDidTapAddManually(router: router)

        // Then
        #expect(router.addExpenseSheet == .manualEntry)
    }

    @Test
    func onUserDidTapSayExpense_opensVoice() async throws {
        // Given
        let sut: HomeViewModel = try await makeSUT(availability: .available)
        let router: Router = Router()

        // When
        sut.onUserDidTapSayExpense(router: router)

        // Then
        #expect(router.addExpenseSheet == .voice)
    }

    @Test
    func onUserDidTapSayExpense_explainsWhy_whenVoiceIsntReady() async throws {
        // Given
        let sut: HomeViewModel = try await makeSUT(availability: .notReady)
        let router: Router = Router()

        // When
        sut.onUserDidTapSayExpense(router: router)

        // Then
        #expect(router.addExpenseSheet == .voiceNotReady)
    }

    // MARK: - Helpers

    private func makeSUT(availability: VoiceAvailability) async throws -> HomeViewModel {
        let repositories: Repositories = try await Repositories.inMemory()
        return HomeViewModel(
            repositories: repositories,
            deletion: ExpenseDeletionState(expenses: repositories.expenses),
            defaults: try #require(UserDefaults(suiteName: UUID().uuidString)),
            notificationCenter: NotificationCenter(),
            modelAvailability: FixedAvailability(current: availability)
        )
    }
}
