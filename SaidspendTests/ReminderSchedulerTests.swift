import Foundation
import SaidspendTestSupport
import Testing
@testable import Saidspend

@Suite("Reminder scheduler", .tags(.reminders))
struct ReminderSchedulerTests {
    // MARK: - On and off

    @Test
    func reschedule_setsNothing_whenAllAreOff() async throws {
        // Given
        let notifications: FakeNotifications = FakeNotifications()
        let sut: ReminderScheduler = try makeSUT(on: [], notifications: notifications)

        // When
        await sut.reschedule(asOf: try day(2026, 11, 28))

        // Then
        #expect(notifications.waiting.isEmpty)
    }

    @Test
    func reschedule_staysUnderTheLimit_whenAllAreOn() async throws {
        // Given
        let notifications: FakeNotifications = FakeNotifications()
        let sut: ReminderScheduler = try makeSUT(on: ReminderType.allCases, notifications: notifications)

        // When
        await sut.reschedule(asOf: try day(2026, 11, 28))

        // Then
        // 30 daily, 1 weekly and 12 month-end. iOS allows 64.
        #expect(notifications.waiting.count == 43)
        #expect(Set(notifications.waiting.map(\.identifier)).count == 43)
    }

    @Test
    func reschedule_removesAReminder_afterItsTurnedOff() async throws {
        // Given
        let notifications: FakeNotifications = FakeNotifications()
        let setting: ReminderSetting = try makeSetting(on: [.daily, .weeklySummary])
        let sut: ReminderScheduler = makeSUT(setting: setting, notifications: notifications)
        await sut.reschedule(asOf: try day(2026, 11, 28))
        setting.setIsOn(false, for: .daily)

        // When
        await sut.reschedule(asOf: try day(2026, 11, 28))

        // Then
        #expect(notifications.waiting.map(\.identifier) == ["reminder.weeklySummary"])
    }

    @Test
    func reschedule_leavesOtherNotificationsAlone() async throws {
        // Given
        let other: ReminderNotification = ReminderNotification(
            identifier: "bill.phone",
            title: "",
            body: "",
            date: DateComponents(),
            repeats: false
        )
        let notifications: FakeNotifications = FakeNotifications(waiting: [other])
        let sut: ReminderScheduler = try makeSUT(on: [], notifications: notifications)

        // When
        await sut.reschedule(asOf: try day(2026, 11, 28))

        // Then
        #expect(notifications.waiting == [other])
    }

    // MARK: - Setting them again

    @Test
    func reschedule_movesTheDaysAhead_whenTheAppOpensLater() async throws {
        // Given
        let notifications: FakeNotifications = FakeNotifications()
        let sut: ReminderScheduler = try makeSUT(on: [.daily], notifications: notifications)
        await sut.reschedule(asOf: try day(2026, 11, 28))

        // When
        await sut.reschedule(asOf: try day(2026, 12, 8))

        // Then
        #expect(notifications.waiting.count == 30)
        #expect(notifications.waiting.first?.identifier == "reminder.daily.2026-12-8")
        #expect(notifications.waiting.last?.identifier == "reminder.daily.2027-1-6")
    }

    @Test
    func reschedule_usesTheNewTime_afterItChanges() async throws {
        // Given
        let notifications: FakeNotifications = FakeNotifications()
        let setting: ReminderSetting = try makeSetting(on: [.daily])
        let sut: ReminderScheduler = makeSUT(setting: setting, notifications: notifications)
        await sut.reschedule(asOf: try day(2026, 11, 28))
        setting.setTime(ReminderTime(hour: 21, minute: 30), for: .daily)

        // When
        await sut.reschedule(asOf: try day(2026, 11, 28))

        // Then
        #expect(notifications.waiting.count == 30)
        #expect(notifications.waiting.allSatisfy { $0.date.hour == 21 && $0.date.minute == 30 })
    }

    // MARK: - Words

    @Test
    func reschedule_asksWhetherThereIsAnythingToLog() async throws {
        // Given
        let notifications: FakeNotifications = FakeNotifications()
        let sut: ReminderScheduler = try makeSUT(on: [.daily], notifications: notifications)

        // When
        await sut.reschedule(asOf: try day(2026, 11, 28))

        // Then
        #expect(notifications.waiting.allSatisfy { $0.title == "Anything to log today?" && $0.body.isEmpty })
    }

    @Test
    func reschedule_repeatsTheWeeklyOne() async throws {
        // Given
        let notifications: FakeNotifications = FakeNotifications()
        let sut: ReminderScheduler = try makeSUT(on: [.weeklySummary], notifications: notifications)

        // When
        await sut.reschedule(asOf: try day(2026, 11, 28))

        // Then
        let weekly: ReminderNotification = try #require(notifications.waiting.first)
        #expect(weekly.repeats)
        #expect(weekly.title == "Your week is ready to look at")
        #expect(weekly.body == "See how it went.")
    }

    @Test
    func reschedule_namesTheMonthThatEnds() async throws {
        // Given
        let notifications: FakeNotifications = FakeNotifications()
        let sut: ReminderScheduler = try makeSUT(on: [.monthEndRecap], notifications: notifications)

        // When
        await sut.reschedule(asOf: try day(2026, 11, 28))

        // Then
        #expect(notifications.waiting.first?.title == "Your month is ready to look at")
        #expect(notifications.waiting.prefix(2).map(\.body) == [
            "See where November went.",
            "See where December went.",
        ])
    }

    // MARK: - Helpers

    private func makeSUT(
        on reminders: [ReminderType],
        notifications: FakeNotifications
    ) throws -> ReminderScheduler {
        makeSUT(setting: try makeSetting(on: reminders), notifications: notifications)
    }

    private func makeSUT(
        setting: ReminderSetting,
        notifications: FakeNotifications
    ) -> ReminderScheduler {
        ReminderScheduler(
            setting: setting,
            notifications: notifications,
            calendar: testCalendar
        )
    }

    private func makeSetting(on reminders: [ReminderType]) throws -> ReminderSetting {
        let defaults: UserDefaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let setting: ReminderSetting = ReminderSetting(defaults: defaults)
        for reminder in reminders {
            setting.setIsOn(true, for: reminder)
        }
        return setting
    }
}
