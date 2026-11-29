//
//  SaidspendApp.swift
//  Saidspend
//
//  Created by Viswa Kodela on 2026-11-28.
//

import SwiftData
import SwiftUI

@main
struct SaidspendApp: App {
    private let modelContainer: ModelContainer

    init() {
        do {
            modelContainer = try ModelContainerFactory.make()
            try CategoryStore(context: modelContainer.mainContext).seedDefaults()
        } catch {
            fatalError("Couldn't open the Saidspend store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(modelContainer)
    }
}
