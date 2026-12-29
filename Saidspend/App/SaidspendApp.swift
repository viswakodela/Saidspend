//
//  SaidspendApp.swift
//  Saidspend
//
//  Created by Viswa Kodela on 2026-11-28.
//

import MobileDesignSystem
import SaidspendRepository
// The only app file that imports the SwiftData store.
import SaidspendStoreSwiftData
import SwiftUI
import UIKit // rule-ok: SwiftUI can't tint only alerts, which iOS 25 and earlier need

@main
struct SaidspendApp: App {
    private let repositories: Repositories
    private let onboardingViewModel: OnboardingViewModel
    private let seedsSampleData: Bool
    private let reminderScheduler: ReminderScheduler = ReminderScheduler()

    init() {
        DesignSystem.registerFonts()
        Self.useLabelColorForAlertButtons()
        #if DEBUG
        print(ProcessInfo.processInfo.arguments)
        let launchOptions: LaunchOptions = LaunchOptions()
        seedsSampleData = launchOptions.usesSampleData
        onboardingViewModel = OnboardingViewModel(launchOptions)
        #else
        seedsSampleData = false
        onboardingViewModel = OnboardingViewModel()
        #endif
        do {
            let store: SwiftDataStore = try SwiftDataStore.make(seedsSampleData ? .inMemory : .local)
            repositories = Repositories(store)
            #if DEBUG
            print("SwiftData store: \(store.storeURL?.path(percentEncoded: false) ?? "in memory")")
            #endif
        } catch {
            fatalError("Couldn't open the Saidspend store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView(onboardingViewModel: onboardingViewModel)
                .environment(repositories)
                .task {
                    do {
                        try await repositories.categories.seedDefaults()
                        #if DEBUG
                        if seedsSampleData {
                            try await SampleData.seed(into: repositories)
                        }
                        #endif
                    } catch {
                        assertionFailure("Couldn't seed the store: \(error)")
                    }
                    await addDueRepeatingExpenses()
                    await reminderScheduler.reschedule(asOf: .now)
                }
                .task {
                    for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                        await addDueRepeatingExpenses()
                        await reminderScheduler.reschedule(asOf: .now)
                    }
                }
        }
    }

    /// Alert buttons take the app's accent colour before iOS 26, which is too pale to read.
    /// From iOS 26 they use the label colour, as long as no `.tint` is set above the alert.
    private static func useLabelColorForAlertButtons() {
        if #unavailable(iOS 26) {
            UIView.appearance(whenContainedInInstancesOf: [UIAlertController.self]).tintColor = UIColor(Color.label)
        }
    }

    private func addDueRepeatingExpenses() async {
        do {
            try await repositories.expenses.addDueRepeatingExpenses(asOf: .now)
        } catch {
            assertionFailure("Couldn't add the repeating expenses: \(error)")
        }
    }
}

private extension Repositories {
    convenience init(_ store: SwiftDataStore) {
        self.init(
            expenses: store,
            categories: store,
            changes: store
        )
    }
}

#if DEBUG
private extension OnboardingViewModel {
    convenience init(_ launchOptions: LaunchOptions) {
        guard let voiceAvailability = launchOptions.onboardingVoiceAvailability else {
            self.init(isPresented: launchOptions.showsOnboarding)
            return
        }
        self.init(
            isPresented: launchOptions.showsOnboarding,
            modelAvailability: SimulatedAvailability(current: voiceAvailability)
        )
    }
}

extension Repositories {
    // An empty in-memory store with the default categories, for previews.
    static func inMemory() async throws -> Repositories {
        let repositories: Repositories = Repositories(try SwiftDataStore.make(.inMemory))
        try await repositories.categories.seedDefaults()
        return repositories
    }
}
#endif
