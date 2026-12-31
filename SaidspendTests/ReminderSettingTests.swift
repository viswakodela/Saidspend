import Foundation
import SaidspendTestSupport
import Testing
@testable import Saidspend

@Suite("Reminder setting", .tags(.reminders))
struct ReminderSettingTests {
    // MARK: - On and off

    @Test(arguments: ReminderType.allCases)
    func isOn_isFalse_untilTurnedOn(reminder: ReminderType) throws {
        // When
        let sut: ReminderSetting = try makeSUT()

        // Then
        #expect(!sut.isOn(reminder))
    }

    @Test
    func setIsOn_changesOnlyThatReminder() throws {
        // Given
        let sut: ReminderSetting = try makeSUT()

        // When
        sut.setIsOn(true, for: .weeklySummary)

        // Then
        #expect(ReminderType.allCases.filter(sut.isOn) == [.weeklySummary])
    }

    // MARK: - Time

    @Test(arguments: [
        (ReminderType.daily, 20),
        (ReminderType.weeklySummary, 19),
        (ReminderType.monthEndRecap, 19),
    ])
    func time_isTheDefault_untilChanged(reminder: ReminderType, hour: Int) throws {
        // When
        let sut: ReminderSetting = try makeSUT()

        // Then
        #expect(sut.time(for: reminder) == ReminderTime(hour: hour, minute: 0))
    }

    @Test
    func setTime_isRemembered() throws {
        // Given
        let defaults: UserDefaults = try makeDefaults()
        let time: ReminderTime = ReminderTime(hour: 21, minute: 45)

        // When
        makeSUT(defaults: defaults).setTime(time, for: .daily)

        // Then
        #expect(makeSUT(defaults: defaults).time(for: .daily) == time)
    }

    @Test
    func setTime_keepsMidnight() throws {
        // Given
        let sut: ReminderSetting = try makeSUT()
        let midnight: ReminderTime = ReminderTime(hour: 0, minute: 0)

        // When
        sut.setTime(midnight, for: .daily)

        // Then
        #expect(sut.time(for: .daily) == midnight)
    }

    // MARK: - Helpers

    private func makeSUT() throws -> ReminderSetting {
        makeSUT(defaults: try makeDefaults())
    }

    private func makeSUT(defaults: UserDefaults) -> ReminderSetting {
        ReminderSetting(defaults: defaults)
    }

    private func makeDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: UUID().uuidString))
    }
}
