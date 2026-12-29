/// The onboarding screens, in the order they show.
enum OnboardingStep: Int, CaseIterable {
    case addingExpenses
    case privacy

    var number: Int {
        rawValue + 1
    }
}
