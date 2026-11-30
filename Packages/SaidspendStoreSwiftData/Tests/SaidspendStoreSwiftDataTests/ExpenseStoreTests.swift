import Foundation
import SwiftData
import Testing
import SaidspendRepository
@testable import SaidspendStoreSwiftData

@Suite("Expenses")
struct ExpenseStoreTests {
    // MARK: Saving

    @Test("Saving a draft returns a complete expense that hasn't been edited yet")
    func save() async throws {
        let store: SwiftDataStore = try await makeStore()
        let groceries: ExpenseCategory = try await store.category(.groceries)
        let draft: ExpenseDraft = try ExpenseDraft(
            title: " Milk ",
            amount: 3.5,
            currencyCode: "EUR",
            place: "Corner shop",
            date: day(2026, 11, 3),
            categoryID: groceries.id,
            source: .voice,
            spokenText: "three fifty on milk"
        )

        let saved: Expense = try await store.save(draft)

        #expect(saved.title == "Milk")
        #expect(saved.amount == 3.5)
        #expect(saved.currencyCode == "EUR")
        #expect(saved.category == groceries)
        #expect(saved.source == .voice)
        #expect(saved.spokenText == "three fifty on milk")
        #expect(saved.updatedAt == nil)
        #expect(try await store.expense(id: saved.id) == saved)
    }

    @Test("A draft without an amount can't be saved")
    func incompleteDraft() async throws {
        let store: SwiftDataStore = try await makeStore()
        await #expect(throws: RepositoryError.incompleteDraft(missing: [.amount])) {
            try await store.save(ExpenseDraft(title: "Lunch"))
        }
        #expect(try await store.allExpenses().isEmpty)
    }

    @Test("A draft without a title can't be saved")
    func draftNeedsTitle() async throws {
        let store: SwiftDataStore = try await makeStore()
        await #expect(throws: RepositoryError.incompleteDraft(missing: [.title])) {
            try await store.save(ExpenseDraft(amount: 5))
        }
        #expect(try await store.allExpenses().isEmpty)
    }

    @Test("A draft with no category, or a category that's gone, is saved as Other")
    func missingCategoryBecomesOther() async throws {
        let store: SwiftDataStore = try await makeStore()
        let noCategory: Expense = try await store.save(ExpenseDraft(title: "Test", amount: 5))
        let goneCategory: Expense = try await store.save(ExpenseDraft(title: "Test", amount: 5, categoryID: UUID()))

        #expect(noCategory.category.isOther)
        #expect(goneCategory.category.isOther)
    }

    @Test("Amounts are saved exactly", arguments: ["0.30", "42.50", "1999.99", "0.01"])
    func amountIsExact(text: String) async throws {
        let store: SwiftDataStore = try await makeStore()
        let amount: Decimal = try #require(Decimal(string: text))
        let saved: Expense = try await store.save(ExpenseDraft(title: "Test", amount: amount))
        #expect(try await store.expense(id: saved.id)?.amount == amount)
    }

    @Test("A stored expense with no category is shown as Other")
    func nilCategoryMapsToOther() async throws {
        let store: SwiftDataStore = try await makeStore()
        let context: ModelContext = ModelContext(store.modelContainer)
        let orphan: ExpenseEntity = ExpenseEntity(category: nil)
        orphan.amount = 9
        context.insert(orphan)
        try context.save()

        #expect(try await store.expense(id: orphan.id)?.category.isOther == true)
    }

    @Test("Saving and updating keep the day only, not the time")
    func dateOnly() async throws {
        let store: SwiftDataStore = try await makeStore()
        let saved: Expense = try await store.save(
            ExpenseDraft(
                title: "Test",
                amount: 5,
                date: try day(2026, 11, 3, hour: 15)
            )
        )
        #expect(saved.date == (try day(2026, 11, 3, hour: 0)))

        var draft: ExpenseDraft = ExpenseDraft(editing: saved)
        draft.date = try day(2026, 11, 4, hour: 21)
        let updated: Expense = try await store.update(saved.id, with: draft)
        #expect(updated.date == (try day(2026, 11, 4, hour: 0)))
    }

    // MARK: Updating, deleting, undo

    @Test("Updating changes the fields and sets the updated date, not the created date")
    func update() async throws {
        let store: SwiftDataStore = try await makeStore()
        let saved: Expense = try await store.save(ExpenseDraft(title: "Lunch", amount: 12))
        var draft: ExpenseDraft = ExpenseDraft(editing: saved)
        draft.title = "Team lunch"
        draft.amount = 48

        let updated: Expense = try await store.update(saved.id, with: draft)

        #expect(updated.title == "Team lunch")
        #expect(updated.amount == 48)
        #expect(updated.createdAt == saved.createdAt)
        #expect(updated.updatedAt != nil)
    }

    @Test("Updating or deleting an unknown expense fails")
    func unknownExpense() async throws {
        let store: SwiftDataStore = try await makeStore()
        await #expect(throws: RepositoryError.notFound) {
            try await store.update(UUID(), with: ExpenseDraft(title: "Test", amount: 1))
        }
        await #expect(throws: RepositoryError.notFound) {
            try await store.delete(UUID())
        }
    }

    @Test("Delete then Undo puts the expense back exactly as it was")
    func deleteAndRestore() async throws {
        let store: SwiftDataStore = try await makeStore()
        let travel: ExpenseCategory = try await store.category(.travel)
        let saved: Expense = try await store.save(
            ExpenseDraft(
                title: "Train",
                amount: 27,
                place: "Station",
                categoryID: travel.id
            )
        )

        let deleted: Expense = try await store.delete(saved.id)
        #expect(deleted == saved)
        #expect(try await store.expense(id: saved.id) == nil)

        try await store.restore(deleted)
        #expect(try await store.expense(id: saved.id) == saved)
    }

    @Test("Delete all removes expenses and custom categories, but keeps the built-ins")
    func deleteAll() async throws {
        let store: SwiftDataStore = try await makeStore()
        try await store.createCategory(name: "Pets", symbolName: "pawprint")
        try await store.save(ExpenseDraft(title: "Test", amount: 1))

        try await store.deleteAll()

        #expect(try await store.allExpenses().isEmpty)
        #expect(try await store.categories().count == BuiltInCategory.allCases.count)
    }

    // MARK: Reading

    @Test("Expenses in a range are newest first and exclude the range's end")
    func expensesInRange() async throws {
        let store: SwiftDataStore = try await makeStore()
        try await store.save(
            ExpenseDraft(
                title: "Oct 31",
                amount: 1,
                date: day(2026, 10, 31)
            )
        )
        try await store.save(
            ExpenseDraft(
                title: "Nov 2",
                amount: 1,
                date: day(2026, 11, 2)
            )
        )
        try await store.save(
            ExpenseDraft(
                title: "Nov 20",
                amount: 1,
                date: day(2026, 11, 20)
            )
        )
        try await store.save(
            ExpenseDraft(
                title: "Dec 1",
                amount: 1,
                date: day(2026, 12, 1, hour: 0)
            )
        )

        let november: [Expense] = try await store.expenses(in: november2026())

        #expect(november.map(\.title) == ["Nov 20", "Nov 2"])
    }

    @Test("Search matches title, place and notes, ignoring case and accents")
    func search() async throws {
        let store: SwiftDataStore = try await makeStore()
        let food: ExpenseCategory = try await store.category(.foodAndDining)
        try await store.save(
            ExpenseDraft(
                title: "Dinner",
                amount: 42.5,
                place: "Sakura Sushi",
                categoryID: food.id
            )
        )
        try await store.save(
            ExpenseDraft(
                title: "Coffee",
                amount: 4,
                notes: "Café with Sam"
            )
        )
        try await store.save(ExpenseDraft(title: "Bus", amount: 2))

        let sakura: [Expense] = try await store.search(
            "sakura",
            in: nil,
            categoryID: nil
        )
        let cafe: [Expense] = try await store.search(
            "cafe",
            in: nil,
            categoryID: nil
        )
        let inFood: [Expense] = try await store.search(
            "",
            in: nil,
            categoryID: food.id
        )
        let everything: [Expense] = try await store.search(
            "",
            in: nil,
            categoryID: nil
        )

        #expect(sakura.map(\.title) == ["Dinner"])
        #expect(cafe.map(\.title) == ["Coffee"])
        #expect(inFood.map(\.title) == ["Dinner"])
        #expect(everything.count == 3)
    }

    // MARK: Totals

    @Test("Daily totals add up each day in one currency, oldest first")
    func dailyTotals() async throws {
        let store: SwiftDataStore = try await makeStore()
        try await store.save(
            ExpenseDraft(
                title: "Test",
                amount: Decimal(string: "0.1"),
                currencyCode: "USD",
                date: day(2026, 11, 3, hour: 9)
            )
        )
        try await store.save(
            ExpenseDraft(
                title: "Test",
                amount: Decimal(string: "0.2"),
                currencyCode: "USD",
                date: day(2026, 11, 3, hour: 20)
            )
        )
        try await store.save(
            ExpenseDraft(
                title: "Test",
                amount: 10,
                currencyCode: "USD",
                date: day(2026, 11, 1)
            )
        )
        try await store.save(
            ExpenseDraft(
                title: "Test",
                amount: 99,
                currencyCode: "EUR",
                date: day(2026, 11, 3)
            )
        )

        let totals: [DailyTotal] = try await store.dailyTotals(in: november2026(), currencyCode: "USD")

        let expected: [DailyTotal] = [
            DailyTotal(day: try day(2026, 11, 1, hour: 0), total: 10),
            DailyTotal(day: try day(2026, 11, 3, hour: 0), total: try #require(Decimal(string: "0.3"))),
        ]
        #expect(totals == expected)
    }

    @Test("Category totals are biggest first, and uncategorised spending counts as Other")
    func categoryTotals() async throws {
        let store: SwiftDataStore = try await makeStore()
        let food: ExpenseCategory = try await store.category(.foodAndDining)
        try await store.save(
            ExpenseDraft(
                title: "Test",
                amount: 30,
                currencyCode: "USD",
                date: day(2026, 11, 2),
                categoryID: food.id
            )
        )
        try await store.save(
            ExpenseDraft(
                title: "Test",
                amount: 20,
                currencyCode: "USD",
                date: day(2026, 11, 3),
                categoryID: food.id
            )
        )
        try await store.save(
            ExpenseDraft(
                title: "Test",
                amount: 5,
                currencyCode: "USD",
                date: day(2026, 11, 4)
            )
        )

        let totals: [CategoryTotal] = try await store.categoryTotals(in: november2026(), currencyCode: "USD")

        #expect(totals.map(\.category.name) == ["Food & Dining", "Other"])
        #expect(totals.map(\.total) == [50, 5])
        #expect(totals.map(\.count) == [2, 1])
    }

    // MARK: Duplicates

    @Test("A recent expense with the same amount and place is a possible duplicate")
    func possibleDuplicates() async throws {
        let store: SwiftDataStore = try await makeStore()
        let first: Expense = try await store.save(
            ExpenseDraft(
                title: "Dinner",
                amount: 42.5,
                currencyCode: "USD",
                place: "Sakura Sushi"
            )
        )

        let sameAgain: ExpenseDraft = ExpenseDraft(
            title: "Test",
            amount: 42.5,
            currencyCode: "USD",
            place: "sakura sushi "
        )
        let differentAmount: ExpenseDraft = ExpenseDraft(
            title: "Test",
            amount: 40,
            currencyCode: "USD",
            place: "Sakura Sushi"
        )
        let differentPlace: ExpenseDraft = ExpenseDraft(
            title: "Test",
            amount: 42.5,
            currencyCode: "USD",
            place: "Ramen Bar"
        )

        #expect(try await store.possibleDuplicates(of: sameAgain).map(\.id) == [first.id])
        #expect(try await store.possibleDuplicates(of: differentAmount).isEmpty)
        #expect(try await store.possibleDuplicates(of: differentPlace).isEmpty)
        #expect(try await store.possibleDuplicates(of: ExpenseDraft(title: "Test", place: "Sakura Sushi")).isEmpty)
    }

    // MARK: Change stream

    @Test("Saving, updating and deleting each send an expenses change")
    func changeStream() async throws {
        let store: SwiftDataStore = try await makeStore()
        var changes: AsyncStream<Set<StoreChange>>.Iterator = await store.changes().makeAsyncIterator()

        let saved: Expense = try await store.save(ExpenseDraft(title: "Test", amount: 5))
        #expect(await changes.next() == [.expenses])

        try await store.update(saved.id, with: ExpenseDraft(title: "Test", amount: 6))
        #expect(await changes.next() == [.expenses])

        try await store.delete(saved.id)
        #expect(await changes.next() == [.expenses])
    }

    @Test("Every listener gets every change")
    func multipleListeners() async throws {
        let store: SwiftDataStore = try await makeStore()
        var first: AsyncStream<Set<StoreChange>>.Iterator = await store.changes().makeAsyncIterator()
        var second: AsyncStream<Set<StoreChange>>.Iterator = await store.changes().makeAsyncIterator()

        try await store.createCategory(name: "Pets", symbolName: "pawprint")

        #expect(await first.next() == [.categories])
        #expect(await second.next() == [.categories])
    }

    @Test("Has expenses is false until one is saved, at any date")
    func hasExpenses() async throws {
        let store: SwiftDataStore = try await makeStore()
        #expect(try await store.hasExpenses() == false)

        let draft: ExpenseDraft = ExpenseDraft(
            title: "Test",
            amount: 5,
            currencyCode: "USD",
            date: try day(2024, 3, 1)
        )
        try await store.save(draft)

        #expect(try await store.hasExpenses())
    }
}
