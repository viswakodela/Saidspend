import Testing

extension Tag {
    @Tag static var home: Self
    @Tag static var addExpense: Self
    @Tag static var allExpenses: Self
    @Tag static var categories: Self
    @Tag static var repeating: Self
    @Tag static var voice: Self
    @Tag static var settings: Self
    @Tag static var onboarding: Self
    @Tag static var reminders: Self
    /// Tests that call the real on-device model. The Saidspend test plan leaves them out.
    @Tag static var realModel: Self
}
