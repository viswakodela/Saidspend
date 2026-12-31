import UserNotifications

/// The notifications waiting on the phone. `LocalNotifications` is the real one; tests keep
/// their own list.
protocol NotificationScheduling {
    func waitingIdentifiers() async -> [String]

    /// Replaces a waiting notification with the same identifier.
    func add(_ notification: ReminderNotification) async throws

    func remove(_ identifiers: [String])
}

/// Hands reminders to iOS, which shows them even when the app isn't running. No server.
struct LocalNotifications: NotificationScheduling {
    func waitingIdentifiers() async -> [String] {
        await UNUserNotificationCenter.current().pendingNotificationRequests().map(\.identifier)
    }

    func add(_ notification: ReminderNotification) async throws {
        let content: UNMutableNotificationContent = UNMutableNotificationContent()
        content.title = notification.title
        content.body = notification.body
        content.sound = .default
        let trigger: UNCalendarNotificationTrigger = UNCalendarNotificationTrigger(
            dateMatching: notification.date,
            repeats: notification.repeats
        )
        let request: UNNotificationRequest = UNNotificationRequest(
            identifier: notification.identifier,
            content: content,
            trigger: trigger
        )
        try await UNUserNotificationCenter.current().add(request)
    }

    func remove(_ identifiers: [String]) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }
}
