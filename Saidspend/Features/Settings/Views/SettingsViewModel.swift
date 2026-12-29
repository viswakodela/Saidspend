import Foundation
import OSLog
import SaidspendRepository

@Observable
final class SettingsViewModel {
    // MARK: - State
    private(set) var isVoiceInputOn: Bool {
        didSet {
            voiceInputSetting.isOn = isVoiceInputOn
        }
    }

    /// How many categories there are, or nil until they're read.
    private(set) var categoryCount: Int?

    /// How many expenses still repeat, or nil until they're read.
    private(set) var repeatingExpenseCount: Int?

    let currencyCode: String
    let version: String

    var voiceAvailability: VoiceAvailability {
        modelAvailability.current
    }

    // MARK: - Dependencies
    private let repositories: Repositories
    private let voiceInputSetting: VoiceInputSetting
    private let modelAvailability: any LanguageModelAvailability

    // MARK: - Constants
    private static let logger: Logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Saidspend",
        category: "Settings"
    )

    // MARK: - Init
    init(
        repositories: Repositories,
        currencyCode: String = Locale.current.currency?.identifier ?? "USD",
        bundle: Bundle = .main,
        defaults: UserDefaults = .standard,
        modelAvailability: any LanguageModelAvailability = SystemLanguageModelAvailability()
    ) {
        let voiceInputSetting: VoiceInputSetting = VoiceInputSetting(defaults: defaults)
        self.repositories = repositories
        self.voiceInputSetting = voiceInputSetting
        self.currencyCode = currencyCode
        self.modelAvailability = modelAvailability
        isVoiceInputOn = voiceInputSetting.isOn
        version = Self.version(of: bundle)
    }

    // MARK: - Entry point

    /// Runs again when the user comes back from Categories or Repeating, where the counts can change.
    func onViewAppear() async {
        do {
            let categories: [ExpenseCategory] = try await repositories.categories.categories()
            categoryCount = categories.count
        } catch {
            Self.logger.error("The categories couldn't load: \(error)")
        }
        do {
            repeatingExpenseCount = try await repositories.expenses.repeatingExpenses(asOf: .now).count
        } catch {
            Self.logger.error("The repeating expenses couldn't load: \(error)")
        }
    }

    // MARK: - User actions
    func onUserDidTurnVoiceInput(on isOn: Bool) {
        isVoiceInputOn = isOn
    }

    // MARK: - Version

    // The version and the build number, such as "1.0 (1)".
    private static func version(of bundle: Bundle) -> String {
        let version: String = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
        let build: String = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "–"
        return "\(version) (\(build))"
    }
}
