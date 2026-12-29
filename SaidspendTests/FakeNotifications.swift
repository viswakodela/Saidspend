@testable import Saidspend

/// Keeps the waiting notifications in a list, because tests can't ask iOS for permission.
final class FakeNotifications: NotificationScheduling {
    private(set) var waiting: [ReminderNotification]

    init(waiting: [ReminderNotification] = []) {
        self.waiting = waiting
    }

    func waitingIdentifiers() async -> [String] {
        waiting.map(\.identifier)
    }

    func add(_ notification: ReminderNotification) async throws {
        remove([notification.identifier])
        waiting.append(notification)
    }

    func remove(_ identifiers: [String]) {
        waiting.removeAll { identifiers.contains($0.identifier) }
    }
}
