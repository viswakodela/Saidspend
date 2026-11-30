//
//  SaidspendApp.swift
//  Saidspend
//
//  Created by Viswa Kodela on 2026-11-28.
//

import SaidspendRepository
// The only app file that imports the SwiftData store.
import SaidspendStoreSwiftData
import SwiftUI

@main
struct SaidspendApp: App {
    private let repositories: Repositories

    init() {
        do {
            let store = try SwiftDataStore.make(.local)
            repositories = Repositories(
                expenses: store,
                categories: store,
                changes: store
            )
        } catch {
            fatalError("Couldn't open the Saidspend store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(repositories)
                .task {
                    do {
                        try await repositories.categories.seedDefaults()
                    } catch {
                        assertionFailure("Couldn't seed the default categories: \(error)")
                    }
                }
        }
    }
}
