import Foundation

/// Which reminders are on, and at what time. All are off until the user turns them on, and
/// Delete All Data doesn't change them.
struct ReminderSetting {
    let defaults: UserDefaults

    func isOn(_ reminder: Reminder) -> Bool {
        defaults.bool(forKey: isOnKey(for: reminder))
    }

    func setIsOn(_ isOn: Bool, for reminder: Reminder) {
        defaults.set(isOn, forKey: isOnKey(for: reminder))
    }

    func time(for reminder: Reminder) -> ReminderTime {
        guard let minutes = defaults.object(forKey: timeKey(for: reminder)) as? Int else {
            return reminder.defaultTime
        }
        return ReminderTime(minutesSinceMidnight: minutes)
    }

    func setTime(_ time: ReminderTime, for reminder: Reminder) {
        defaults.set(time.minutesSinceMidnight, forKey: timeKey(for: reminder))
    }

    // MARK: - Keys

    private func isOnKey(for reminder: Reminder) -> String {
        "reminders.\(reminder.rawValue).isOn"
    }

    private func timeKey(for reminder: Reminder) -> String {
        "reminders.\(reminder.rawValue).minutesSinceMidnight"
    }
}
