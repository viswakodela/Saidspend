/// The notifications waiting on the phone. `LocalNotifications` is the real one; tests keep
/// their own list.
protocol NotificationScheduling {
    func waitingIdentifiers() async -> [String]

    /// Replaces a waiting notification with the same identifier.
    func add(_ notification: ReminderNotification) async throws

    func remove(_ identifiers: [String])
}
