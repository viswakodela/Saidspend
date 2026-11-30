import Foundation
import SaidspendRepository
import Testing
@testable import SaidspendStoreSwiftData

func makeStore(seeded: Bool = true) async throws -> SwiftDataStore {
    let store: SwiftDataStore = try SwiftDataStore.make(.inMemory)
    if seeded {
        try await store.seedDefaults()
    }
    return store
}

extension SwiftDataStore {
    func category(_ builtIn: BuiltInCategory) async throws -> ExpenseCategory {
        try #require(try await categories().first { $0.builtIn == builtIn })
    }
}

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
    return try #require(Calendar.current.date(from: components))
}

func november2026() throws -> DateInterval {
    DateInterval(
        start: try day(2026, 11, 1, hour: 0),
        end: try day(2026, 12, 1, hour: 0)
    )
}
