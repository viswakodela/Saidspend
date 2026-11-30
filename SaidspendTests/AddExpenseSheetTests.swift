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

    @Test func modelUnavailableHidesVoice() async throws {
        let viewModel: HomeViewModel = try await makeViewModel(availability: .unavailable)
        #expect(!viewModel.isVoiceAvailable)
    }

    @Test func modelAvailableShowsVoice() async throws {
        let viewModel: HomeViewModel = try await makeViewModel(availability: .available)
        #expect(viewModel.isVoiceAvailable)
    }

    @Test func addManuallyOpensManualEntry() async throws {
        let viewModel: HomeViewModel = try await makeViewModel(availability: .available)
        viewModel.addManuallyTapped()
        #expect(viewModel.addExpenseSheet == .manualEntry)
    }

    @Test func sayExpenseOpensVoice() async throws {
        let viewModel: HomeViewModel = try await makeViewModel(availability: .available)
        viewModel.sayExpenseTapped()
        #expect(viewModel.addExpenseSheet == .voice)
    }

    @Test func systemAvailabilityIsForcedOffByDefault() {
        #expect(SystemLanguageModelAvailability().current == .unavailable)
    }
}
