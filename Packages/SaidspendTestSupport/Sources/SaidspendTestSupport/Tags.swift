import Testing

// Every tag the tests use, in the app and in the packages. Only test targets import this package.
extension Tag {
    @Tag public static var home: Self
    @Tag public static var addExpense: Self
    @Tag public static var allExpenses: Self
    @Tag public static var categories: Self
    @Tag public static var repeating: Self
    @Tag public static var voice: Self
    @Tag public static var settings: Self
    @Tag public static var onboarding: Self
    @Tag public static var reminders: Self
    /// Tests that call the real on-device model. The Saidspend test plan leaves them out.
    @Tag public static var realModel: Self
}
