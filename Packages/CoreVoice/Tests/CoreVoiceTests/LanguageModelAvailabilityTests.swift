import FoundationModels
import SaidspendTestSupport
import Testing
@testable import CoreVoice

@MainActor
@Suite("Language model availability", .tags(.voice))
struct LanguageModelAvailabilityTests {
    // MARK: - Model

    @available(iOS 26, *)
    @Test
    func voice_isAvailable_whenTheModelIsReady() {
        #expect(makeSUT(model: .available) == .available)
    }

    @available(iOS 26, *)
    @Test
    func voice_isNotReady_whenAppleIntelligenceIsOff() {
        #expect(makeSUT(model: .unavailable(.appleIntelligenceNotEnabled)) == .notReady)
    }

    @available(iOS 26, *)
    @Test
    func voice_isNotReady_whileTheModelDownloads() {
        #expect(makeSUT(model: .unavailable(.modelNotReady)) == .notReady)
    }

    @available(iOS 26, *)
    @Test
    func voice_isUnavailable_whenThePhoneCantRunTheModel() {
        #expect(makeSUT(model: .unavailable(.deviceNotEligible)) == .unavailable)
    }

    // MARK: - Language

    @Test(arguments: ["en", "en-US", "en-CA", "en-GB"])
    func isPhoneInEnglish_isTrue_inEveryEnglishRegion(language: String) {
        #expect(makeSUT(phoneLanguages: [language]).isPhoneInEnglish)
    }

    @Test
    func voice_isUnavailable_whenEnglishIsntThePhonesFirstLanguage() {
        // When
        let sut: SystemLanguageModelAvailability = makeSUT(phoneLanguages: ["fr-CA", "en-CA"])

        // Then
        #expect(sut.current == .unavailable)
        #expect(!sut.isPhoneInEnglish)
    }

    // MARK: - Helpers

    @available(iOS 26, *)
    private func makeSUT(model: SystemLanguageModel.Availability) -> VoiceAvailability {
        SystemLanguageModelAvailability.voiceAvailability(for: model)
    }

    private func makeSUT(phoneLanguages: [String]) -> SystemLanguageModelAvailability {
        SystemLanguageModelAvailability(phoneLanguages: phoneLanguages)
    }
}
