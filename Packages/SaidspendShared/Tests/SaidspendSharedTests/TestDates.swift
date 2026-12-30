import Foundation
import Testing

// A fixed Gregorian calendar in UTC with weeks starting on Monday, so tests
// don't depend on the machine's region.
let testCalendar: Calendar = {
    var calendar: Calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
    calendar.firstWeekday = 2
    return calendar
}()

func day(
    _ year: Int,
    _ month: Int,
    _ day: Int,
    hour: Int = 12
) throws -> Date {
    let components: DateComponents = DateComponents(
        year: year,
        month: month,
        day: day,
        hour: hour
    )
    return try #require(testCalendar.date(from: components))
}
