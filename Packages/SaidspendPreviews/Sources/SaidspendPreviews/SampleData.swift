#if DEBUG
import Foundation
import SaidspendModels
import SaidspendRepository

// Fake expenses for previews and the -sampleData launch argument.
//
// Fills about 13 months up to today, so the week, month and year ranges all
// have data, plus two expenses that repeat every month. A fixed-seed random
// generator keeps the numbers the same on every run, so previews don't change
// between refreshes. It only goes through the repository protocols, so any
// store works.
public enum SampleData {
    private struct Template {
        let title: String
        let place: String
        let category: BuiltInCategory
        let amounts: ClosedRange<Double>
    }

    private struct MonthlyExpense {
        let title: String
        let amount: Decimal
        /// How many days from now the next one is.
        let daysAhead: Int
    }

    private static let monthlyExpenses: [MonthlyExpense] = [
        MonthlyExpense(
            title: "Gym membership",
            amount: 45,
            daysAhead: 2
        ),
        MonthlyExpense(
            title: "Rent",
            amount: 1200,
            daysAhead: 7
        ),
    ]

    private static let templates: [Template] = [
        Template(
            title: "Coffee & croissant",
            place: "Corner Café",
            category: .foodAndDining,
            amounts: 6...14
        ),
        Template(
            title: "Lunch",
            place: "Sakura Sushi",
            category: .foodAndDining,
            amounts: 14...32
        ),
        Template(
            title: "Dinner out",
            place: "Trattoria Roma",
            category: .foodAndDining,
            amounts: 35...90
        ),
        Template(
            title: "Groceries",
            place: "Market Grocer",
            category: .groceries,
            amounts: 25...120
        ),
        Template(
            title: "Taxi home",
            place: "City Cab",
            category: .transport,
            amounts: 12...35
        ),
        Template(
            title: "Train pass top-up",
            place: "Metro",
            category: .transport,
            amounts: 20...50
        ),
        Template(
            title: "New sneakers",
            place: "Shoe Store",
            category: .shopping,
            amounts: 60...140
        ),
        Template(
            title: "Books",
            place: "Bookshop",
            category: .shopping,
            amounts: 15...45
        ),
        Template(
            title: "Phone bill",
            place: "Carrier",
            category: .billsAndUtilities,
            amounts: 45...70
        ),
        Template(
            title: "Movie tickets",
            place: "Cinema",
            category: .entertainment,
            amounts: 18...36
        ),
        Template(
            title: "Pharmacy",
            place: "Drugstore",
            category: .health,
            amounts: 8...40
        ),
        Template(
            title: "Weekend hotel",
            place: "Harbour Inn",
            category: .travel,
            amounts: 150...320
        ),
    ]

    public static func seed(
        into repositories: Repositories,
        now: Date = .now,
        calendar: Calendar = .current
    ) async throws {
        let categories: [ExpenseCategory] = try await repositories.categories.categories()
        var generator: SeededGenerator = SeededGenerator(seed: 2026)
        let today: Date = calendar.startOfDay(for: now)
        let days: Int = 400

        for offset in 0..<days {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else {
                continue
            }
            let count: Int = Int.random(in: 0...3, using: &generator)
            for _ in 0..<count {
                let template: Template = templates[Int.random(in: 0..<templates.count, using: &generator)]
                let cents: Int = Int(Double.random(in: template.amounts, using: &generator) * 100)
                let draft: ExpenseDraft = ExpenseDraft(
                    title: template.title,
                    amount: Decimal(cents) / 100,
                    place: template.place,
                    date: day,
                    categoryID: categories.first { $0.builtIn == template.category }?.id
                )
                try await repositories.expenses.save(draft)
            }
        }

        // One added by voice, for the detail screen.
        let spokenDraft: ExpenseDraft = ExpenseDraft(
            title: "Dinner",
            amount: 42.50,
            place: "Sakura Sushi",
            date: today,
            categoryID: categories.first { $0.builtIn == .foodAndDining }?.id,
            source: .voice,
            spokenText: "Spent forty-two fifty on dinner at Sakura Sushi"
        )
        try await repositories.expenses.save(spokenDraft)

        // Each started 3 months ago, so there are past ones and one in Upcoming.
        for monthly: MonthlyExpense in monthlyExpenses {
            let nextDate: Date = calendar.date(byAdding: .day, value: monthly.daysAhead, to: today) ?? today
            let draft: ExpenseDraft = ExpenseDraft(
                title: monthly.title,
                amount: monthly.amount,
                date: calendar.date(byAdding: .month, value: -3, to: nextDate) ?? today,
                categoryID: categories.first { $0.builtIn == .billsAndUtilities }?.id,
                repeatSchedule: RepeatSchedule(frequency: .everyMonth)
            )
            try await repositories.expenses.save(draft)
        }
    }
}

// SplitMix64: a tiny deterministic generator, so sample data is identical each run.
private struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z: UInt64 = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
#endif
