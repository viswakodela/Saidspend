import CoreVoice
import SaidspendTestSupport
import Testing
@testable import Saidspend

@MainActor
@Suite("Launch options", .tags(.onboarding))
struct LaunchOptionsTests {
    @Test
    func onboarding_showsTheFirstTime_withNoArguments() {
        // When
        let sut: LaunchOptions = makeSUT([])

        // Then
        #expect(!sut.usesSampleData)
        #expect(sut.showsOnboarding == nil)
        #expect(sut.onboardingVoiceAvailability == nil)
    }

    @Test
    func sampleData_leavesOnboardingOut() {
        // When
        let sut: LaunchOptions = makeSUT(["-sampleData"])

        // Then
        #expect(sut.usesSampleData)
        #expect(sut.showsOnboarding == false)
    }

    @Test
    func onboarding_showsWithSampleData() {
        // When
        let sut: LaunchOptions = makeSUT(["-onboarding", "-sampleData"])

        // Then
        #expect(sut.usesSampleData)
        #expect(sut.showsOnboarding == true)
        #expect(sut.onboardingVoiceAvailability == nil)
    }

    @Test(arguments: [
        ("available", VoiceAvailability.available),
        ("notReady", .notReady),
        ("unavailable", .unavailable),
    ])
    func onboarding_pretendsWhatVoiceCanDo(name: String, availability: VoiceAvailability) {
        // When
        let sut: LaunchOptions = makeSUT(["-onboarding", name])

        // Then
        #expect(sut.showsOnboarding == true)
        #expect(sut.onboardingVoiceAvailability == availability)
    }

    @Test
    func onboarding_asksThePhone_whenTheWordAfterItIsUnknown() {
        // When
        let sut: LaunchOptions = makeSUT(["-onboarding", "sometimes"])

        // Then
        #expect(sut.showsOnboarding == true)
        #expect(sut.onboardingVoiceAvailability == nil)
    }

    // MARK: - Helpers

    private func makeSUT(_ arguments: [String]) -> LaunchOptions {
        LaunchOptions(arguments: ["Saidspend"] + arguments)
    }
}
