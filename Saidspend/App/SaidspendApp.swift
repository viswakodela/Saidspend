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

@main
struct SaidspendApp: App {
    private let repositories: Repositories
    private let seedsSampleData: Bool

    init() {
        DesignSystem.registerFonts()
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
                .tint(.tintColor)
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
