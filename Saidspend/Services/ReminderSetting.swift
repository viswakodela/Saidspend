import Foundation

/// Which reminders are on, and at what time. All are off until the user turns them on, and
/// Delete All Data doesn't change them.
struct ReminderSetting {
    let defaults: UserDefaults

    func isOn(_ reminder: ReminderType) -> Bool {
        defaults.bool(forKey: isOnKey(for: reminder))
    }

    func setIsOn(_ isOn: Bool, for reminder: ReminderType) {
        defaults.set(isOn, forKey: isOnKey(for: reminder))
    }

    func time(for reminder: ReminderType) -> ReminderTime {
        guard let minutes = defaults.object(forKey: timeKey(for: reminder)) as? Int else {
            return reminder.defaultTime
        }
        return ReminderTime(minutesSinceMidnight: minutes)
    }

    func setTime(_ time: ReminderTime, for reminder: ReminderType) {
        defaults.set(time.minutesSinceMidnight, forKey: timeKey(for: reminder))
    }

    // MARK: - Keys

    private func isOnKey(for reminder: ReminderType) -> String {
        "reminders.\(reminder.rawValue).isOn"
    }

    private func timeKey(for reminder: ReminderType) -> String {
        "reminders.\(reminder.rawValue).minutesSinceMidnight"
    }
}
