import Foundation
import OSLog

/// Keeps the phone's waiting notifications in step with `ReminderSetting`.
final class ReminderScheduler {
    // MARK: - State

    private var lastReschedule: Task<Void, Never>?

    // MARK: - Dependencies

    private let setting: ReminderSetting
    private let notifications: any NotificationScheduling
    private let calendar: Calendar

    // MARK: - Constants

    private static let logger: Logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Saidspend",
        category: "Reminders"
    )

    // MARK: - Init

    init(
        setting: ReminderSetting = ReminderSetting(defaults: .standard),
        notifications: any NotificationScheduling = LocalNotifications(),
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) {
        self.setting = setting
        self.notifications = notifications
        self.calendar = calendar
    }

    // MARK: - Entry point

    /// Sets the reminders that are on and removes the rest. Call it after a setting changes,
    /// and when the app opens, so the days ahead stay filled.
    ///
    /// Calls wait for each other. Otherwise a slow one could bring back a reminder that was
    /// just turned off.
    func reschedule(asOf now: Date) async {
        let previous: Task<Void, Never>? = lastReschedule
        let current: Task<Void, Never> = Task {
            await previous?.value
            await replaceWaitingReminders(asOf: now)
        }
        lastReschedule = current
        await current.value
    }

    // MARK: - Scheduling

    private func replaceWaitingReminders(asOf now: Date) async {
        let reminders: [ReminderNotification] = ReminderType.allCases
            .filter(setting.isOn)
            .flatMap { upcoming($0, asOf: now) }
        let wantedIdentifiers: Set<String> = Set(reminders.map(\.identifier))
        let outdatedIdentifiers: [String] = await notifications.waitingIdentifiers().filter { identifier in
            identifier.hasPrefix(ReminderNotification.identifierPrefix) && !wantedIdentifiers.contains(identifier)
        }
        notifications.remove(outdatedIdentifiers)
        for reminder in reminders {
            do {
                try await notifications.add(reminder)
            } catch {
                Self.logger.error("Couldn't schedule \(reminder.identifier): \(error)")
            }
        }
    }

    private func upcoming(_ reminder: ReminderType, asOf now: Date) -> [ReminderNotification] {
        let dates: ReminderDates = ReminderDates(now: now, calendar: calendar)
        let time: ReminderTime = setting.time(for: reminder)
        switch reminder {
        case .daily:
            return dates.daily(at: time).map(ReminderNotification.daily)
        case .weeklySummary:
            return [.weeklySummary(every: dates.everySunday(at: time))]
        case .monthEndRecap:
            return dates.monthEnds(at: time).map { date in
                .monthEndRecap(on: date, monthName: monthName(of: date))
            }
        }
    }

    private func monthName(of date: DateComponents) -> String {
        guard let day = calendar.date(from: date) else {
            return ""
        }
        var month: Date.FormatStyle = .dateTime.month(.wide)
        month.timeZone = calendar.timeZone
        return day.formatted(month)
    }
}
