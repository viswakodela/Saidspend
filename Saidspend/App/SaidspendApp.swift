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
    private let seedsSampleData: Bool

    init() {
        DesignSystem.registerFonts()
        Self.useLabelColorForAlertButtons()
        #if DEBUG
        print(ProcessInfo.processInfo.arguments)
        seedsSampleData = ProcessInfo.processInfo.arguments.contains("-sampleData")
        #else
        seedsSampleData = false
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
            RootTabView()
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
                }
                .task {
                    for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                        await addDueRepeatingExpenses()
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
extension Repositories {
    // An empty in-memory store with the default categories, for previews.
    static func inMemory() async throws -> Repositories {
        let repositories: Repositories = Repositories(try SwiftDataStore.make(.inMemory))
        try await repositories.categories.seedDefaults()
        return repositories
    }
}
#endif
