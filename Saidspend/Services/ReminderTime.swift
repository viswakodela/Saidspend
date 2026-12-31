import Foundation

/// A time of day, such as 8:00 PM, wherever the phone is.
struct ReminderTime: Equatable {
    let hour: Int
    let minute: Int

    private static let minutesInAnHour: Int = 60

    init(
        hour: Int,
        minute: Int
    ) {
        self.hour = hour
        self.minute = minute
    }

    init(minutesSinceMidnight: Int) {
        hour = minutesSinceMidnight / Self.minutesInAnHour
        minute = minutesSinceMidnight % Self.minutesInAnHour
    }

    var minutesSinceMidnight: Int {
        hour * Self.minutesInAnHour + minute
    }
}
