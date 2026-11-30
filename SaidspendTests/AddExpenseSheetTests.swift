import Foundation
import Testing
@testable import Saidspend

@MainActor
@Suite("Add expense sheet", .tags(.home))
struct AddExpenseSheetTests {
    private struct FixedAvailability: LanguageModelAvailability {
        let current: VoiceAvailability
    }

    private func makeViewModel(availability: VoiceAvailability) async throws -> HomeViewModel {
        let repositories: Repositories = try await Repositories.inMemory()
        return HomeViewModel(
            repositories: repositories,
            notificationCenter: NotificationCenter(),
            modelAvailability: FixedAvailability(current: availability)
        )
    }

    @Test func modelUnavailableOpensManualEntry() async throws {
        let viewModel: HomeViewModel = try await makeViewModel(availability: .unavailable)
        viewModel.addExpenseTapped()
        #expect(viewModel.addExpenseSheet == .manualEntry)
    }

    @Test func modelAvailableOpensVoice() async throws {
        let viewModel: HomeViewModel = try await makeViewModel(availability: .available)
        viewModel.addExpenseTapped()
        #expect(viewModel.addExpenseSheet == .voice)
    }

    @Test func systemAvailabilityIsForcedOffByDefault() {
        #expect(SystemLanguageModelAvailability().current == .unavailable)
    }
}
