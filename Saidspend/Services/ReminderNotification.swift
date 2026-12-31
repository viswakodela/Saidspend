import Foundation

/// One reminder waiting to be shown. iOS fixes the words when it's scheduled, so they stay
/// general and never hold an amount.
struct ReminderNotification: Equatable {
    /// Every reminder's identifier starts with this, so other notifications are left alone.
    static let identifierPrefix: String = "reminder."

    let identifier: String
    let title: String
    let body: String
    let date: DateComponents
    let repeats: Bool

    static func daily(on date: DateComponents) -> ReminderNotification {
        ReminderNotification(
            identifier: identifier(for: .daily, on: date),
            title: String(localized: .reminderDailyTitle),
            body: "",
            date: date,
            repeats: false
        )
    }

    static func weeklySummary(every date: DateComponents) -> ReminderNotification {
        ReminderNotification(
            identifier: identifierPrefix + ReminderType.weeklySummary.rawValue,
            title: String(localized: .reminderWeeklyTitle),
            body: String(localized: .reminderWeeklyMessage),
            date: date,
            repeats: true
        )
    }

    static func monthEndRecap(on date: DateComponents, monthName: String) -> ReminderNotification {
        ReminderNotification(
            identifier: identifier(for: .monthEndRecap, on: date),
            title: String(localized: .reminderMonthEndTitle),
            body: String(localized: .reminderMonthEndMessage(monthName)),
            date: date,
            repeats: false
        )
    }

    /// For example "reminder.daily.2026-11-28". The same day always gets the same one, so
    /// scheduling it again replaces it.
    private static func identifier(for reminder: ReminderType, on date: DateComponents) -> String {
        let day: String = [date.year, date.month, date.day]
            .compactMap { $0 }
            .map(String.init)
            .joined(separator: "-")
        return "\(identifierPrefix)\(reminder.rawValue).\(day)"
    }
}
