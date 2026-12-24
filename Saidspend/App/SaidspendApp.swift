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
    private let store: SwiftDataStore

    init() {
        DesignSystem.registerFonts()
        #if DEBUG
        print(ProcessInfo.processInfo.arguments)
        seedsSampleData = ProcessInfo.processInfo.arguments.contains("-sampleData")
        #else
        seedsSampleData = false
        #endif
        do {
            store = try SwiftDataStore.make(seedsSampleData ? .inMemory : .fakeExpenses)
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
                        let store: SwiftDataStore = store
                        let currencyCode: String = Locale.current.currency?.identifier ?? "USD"
                        // `async let` keeps the screen responsive while they're added.
                        async let filled: Void = store.addFakeExpenses(count: 20_000, currencyCode: currencyCode)
                        try await filled
                        #if DEBUG
                        if seedsSampleData {
                            try await SampleData.seed(into: repositories)
                        }
                        #endif
                    } catch {
                        assertionFailure("Couldn't seed the store: \(error)")
                    }
                }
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
