import Foundation

/// The reminders the user can turn on. The raw values are part of what's saved, so don't
/// change them.
enum ReminderType: String, CaseIterable {
    case daily
    case weeklySummary
    case monthEndRecap

    var defaultTime: ReminderTime {
        switch self {
        case .daily:
            ReminderTime(hour: 20, minute: 0)
        case .weeklySummary, .monthEndRecap:
            ReminderTime(hour: 19, minute: 0)
        }
    }
}
