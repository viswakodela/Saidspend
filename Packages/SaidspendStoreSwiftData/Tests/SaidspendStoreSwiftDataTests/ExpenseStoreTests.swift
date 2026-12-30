import Foundation
import SwiftData
import Testing
import SaidspendModels
import SaidspendRepository
@testable import SaidspendStoreSwiftData

@Suite("Expenses")
struct ExpenseStoreTests {
    // MARK: - Saving

    @Test
    func save_returnsACompleteExpenseThatHasNotBeenEdited() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let groceries: ExpenseCategory = try await sut.category(.groceries)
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

        // When
        let saved: Expense = try await sut.save(draft)

        // Then
        #expect(saved.title == "Milk")
        #expect(saved.amount == 3.5)
        #expect(saved.currencyCode == "EUR")
        #expect(saved.category == groceries)
        #expect(saved.source == .voice)
        #expect(saved.spokenText == "three fifty on milk")
        #expect(saved.updatedAt == nil)
        #expect(try await sut.expense(id: saved.id) == saved)
    }

    @Test
    func save_throws_whenAmountIsMissing() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When / Then
        await #expect(throws: RepositoryError.incompleteDraft(missing: [.amount])) {
            try await sut.save(ExpenseDraft(title: "Lunch"))
        }
        #expect(try await sut.allExpenses().isEmpty)
    }

    @Test
    func save_throws_whenTitleIsMissing() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When / Then
        await #expect(throws: RepositoryError.incompleteDraft(missing: [.title])) {
            try await sut.save(ExpenseDraft(amount: 5))
        }
        #expect(try await sut.allExpenses().isEmpty)
    }

    @Test
    func save_usesOther_whenDraftHasNoCategory() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When
        let saved: Expense = try await sut.save(ExpenseDraft(title: "Test", amount: 5))

        // Then
        #expect(saved.category.isOther)
    }

    @Test
    func save_usesOther_whenCategoryNoLongerExists() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When
        let saved: Expense = try await sut.save(
            ExpenseDraft(
                title: "Test",
                amount: 5,
                categoryID: UUID()
            )
        )

        // Then
        #expect(saved.category.isOther)
    }

    @Test(arguments: ["0.30", "42.50", "1999.99", "0.01"])
    func save_keepsTheAmountExactly(text: String) async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let amount: Decimal = try #require(Decimal(string: text))

        // When
        let saved: Expense = try await sut.save(ExpenseDraft(title: "Test", amount: amount))

        // Then
        #expect(try await sut.expense(id: saved.id)?.amount == amount)
    }

    @Test
    func save_keepsTheDayOnly() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When
        let saved: Expense = try await sut.save(
            ExpenseDraft(
                title: "Test",
                amount: 5,
                date: try day(2026, 11, 3, hour: 15)
            )
        )

        // Then
        #expect(saved.date == (try day(2026, 11, 3, hour: 0)))
    }

    // MARK: - Reading

    @Test
    func expense_showsOther_whenStoredCategoryIsMissing() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let context: ModelContext = ModelContext(sut.modelContainer)
        let orphan: ExpenseEntity = ExpenseEntity(category: nil)
        orphan.amount = 9
        context.insert(orphan)
        try context.save()

        // When
        let expense: Expense? = try await sut.expense(id: orphan.id)

        // Then
        #expect(expense?.category.isOther == true)
    }

    @Test
    func expensesIn_areNewestFirstAndExcludeTheRangeEnd() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await sut.save(
            ExpenseDraft(
                title: "Oct 31",
                amount: 1,
                date: day(2026, 10, 31)
            )
        )
        try await sut.save(
            ExpenseDraft(
                title: "Nov 2",
                amount: 1,
                date: day(2026, 11, 2)
            )
        )
        try await sut.save(
            ExpenseDraft(
                title: "Nov 20",
                amount: 1,
                date: day(2026, 11, 20)
            )
        )
        try await sut.save(
            ExpenseDraft(
                title: "Dec 1",
                amount: 1,
                date: day(2026, 12, 1, hour: 0)
            )
        )

        // When
        let november: [Expense] = try await sut.expenses(in: november2026())

        // Then
        #expect(november.map(\.title) == ["Nov 20", "Nov 2"])
    }

    @Test
    func search_matchesPlace_ignoringCase() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveSearchSamples(in: sut)

        // When
        let results: [Expense] = try await sut.search(
            "sakura",
            in: nil,
            categoryID: nil
        )

        // Then
        #expect(results.map(\.title) == ["Dinner"])
    }

    @Test
    func search_matchesNotes_ignoringAccents() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveSearchSamples(in: sut)

        // When
        let results: [Expense] = try await sut.search(
            "cafe",
            in: nil,
            categoryID: nil
        )

        // Then
        #expect(results.map(\.title) == ["Coffee"])
    }

    @Test
    func search_filtersByCategory() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveSearchSamples(in: sut)
        let food: ExpenseCategory = try await sut.category(.foodAndDining)

        // When
        let results: [Expense] = try await sut.search(
            "",
            in: nil,
            categoryID: food.id
        )

        // Then
        #expect(results.map(\.title) == ["Dinner"])
    }

    @Test
    func search_returnsEverything_whenQueryAndCategoryAreEmpty() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveSearchSamples(in: sut)

        // When
        let results: [Expense] = try await sut.search(
            "",
            in: nil,
            categoryID: nil
        )

        // Then
        #expect(results.count == 3)
    }

    @Test
    func hasExpenses_isFalse_whenNothingIsSaved() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When
        let hasExpenses: Bool = try await sut.hasExpenses()

        // Then
        #expect(hasExpenses == false)
    }

    @Test
    func hasExpenses_isTrue_whenAnOldExpenseIsSaved() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await sut.save(
            ExpenseDraft(
                title: "Test",
                amount: 5,
                currencyCode: "USD",
                date: try day(2024, 3, 1)
            )
        )

        // When
        let hasExpenses: Bool = try await sut.hasExpenses()

        // Then
        #expect(hasExpenses)
    }

    @Test(arguments: [(3, false), (4, true)])
    func hasExpensesOnMoreThanThreeDays_countsDaysWithExpenses(dayCount: Int, expected: Bool) async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        for month in 1...dayCount {
            // Two on each day, so counting expenses instead of days would fail.
            try await sut.save(ExpenseDraft(title: "Test", amount: 5, date: try day(2026, month, 10)))
            try await sut.save(ExpenseDraft(title: "Test", amount: 5, date: try day(2026, month, 10)))
        }

        // When
        let hasExpenses: Bool = try await sut.hasExpenses(
            onMoreThan: 3,
            daysBefore: try day(2026, 11, 29, hour: 0)
        )

        // Then
        #expect(hasExpenses == expected)
    }

    // MARK: - Oldest expense

    @Test
    func oldestExpenseDate_isTheEarliestDate_notTheFirstSaved() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await sut.save(ExpenseDraft(title: "Test", amount: 5, date: try day(2026, 11, 28)))
        try await sut.save(ExpenseDraft(title: "Test", amount: 5, date: try day(2025, 3, 5)))
        try await sut.save(ExpenseDraft(title: "Test", amount: 5, date: try day(2026, 12, 15)))

        // When
        let date: Date? = try await sut.oldestExpenseDate()

        // Then
        #expect(date == (try day(2025, 3, 5, hour: 0)))
    }

    @Test
    func oldestExpenseDate_isNil_whenNothingIsSaved() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When
        let date: Date? = try await sut.oldestExpenseDate()

        // Then
        #expect(date == nil)
    }

    // MARK: - Updating, deleting, undo

    @Test
    func update_changesTheFieldsAndSetsUpdatedDateNotCreatedDate() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let saved: Expense = try await sut.save(ExpenseDraft(title: "Lunch", amount: 12))
        var draft: ExpenseDraft = ExpenseDraft(editing: saved)
        draft.title = "Team lunch"
        draft.amount = 48

        // When
        let updated: Expense = try await sut.update(saved.id, with: draft)

        // Then
        #expect(updated.title == "Team lunch")
        #expect(updated.amount == 48)
        #expect(updated.createdAt == saved.createdAt)
        #expect(updated.updatedAt != nil)
    }

    @Test
    func update_keepsTheDayOnly() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let saved: Expense = try await sut.save(ExpenseDraft(title: "Test", amount: 5))
        var draft: ExpenseDraft = ExpenseDraft(editing: saved)
        draft.date = try day(2026, 11, 4, hour: 21)

        // When
        let updated: Expense = try await sut.update(saved.id, with: draft)

        // Then
        #expect(updated.date == (try day(2026, 11, 4, hour: 0)))
    }

    @Test
    func update_throws_whenExpenseIsUnknown() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When / Then
        await #expect(throws: RepositoryError.notFound) {
            try await sut.update(UUID(), with: ExpenseDraft(title: "Test", amount: 1))
        }
    }

    @Test
    func delete_throws_whenExpenseIsUnknown() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When / Then
        await #expect(throws: RepositoryError.notFound) {
            try await sut.delete(UUID())
        }
    }

    @Test
    func delete_removesTheExpenseAndReturnsIt() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let saved: Expense = try await saveTrain(in: sut)

        // When
        let deleted: Expense = try await sut.delete(saved.id)

        // Then
        #expect(deleted == saved)
        #expect(try await sut.expense(id: saved.id) == nil)
    }

    @Test
    func restore_putsADeletedExpenseBackExactlyAsItWas() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let saved: Expense = try await saveTrain(in: sut)
        let deleted: Expense = try await sut.delete(saved.id)

        // When
        try await sut.restore(deleted)

        // Then
        #expect(try await sut.expense(id: saved.id) == saved)
    }

    @Test
    func deleteAll_removesExpensesAndCustomCategoriesButKeepsBuiltIns() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await sut.createCategory(name: "Pets", symbolName: "pawprint")
        try await sut.save(ExpenseDraft(title: "Test", amount: 1))

        // When
        try await sut.deleteAll()

        // Then
        #expect(try await sut.allExpenses().isEmpty)
        #expect(try await sut.categories().count == BuiltInCategory.allCases.count)
    }

    // MARK: - Last deleted

    @Test
    func lastDeletedExpense_isTheLatestOne() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let coffee: Expense = try await sut.save(ExpenseDraft(title: "Coffee", amount: 4))
        let train: Expense = try await saveTrain(in: sut)
        #expect(await sut.lastDeletedExpense() == nil)

        // When
        try await sut.delete(coffee.id)
        try await sut.delete(train.id)

        // Then
        #expect(await sut.lastDeletedExpense() == .one(train))
    }

    @Test
    func lastDeletedExpense_isNil_afterItIsRestored() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let deleted: Expense = try await sut.delete(saveTrain(in: sut).id)

        // When
        try await sut.restore(deleted)

        // Then
        #expect(await sut.lastDeletedExpense() == nil)
    }

    @Test
    func lastDeletedExpense_isNil_afterDeleteAll() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await sut.delete(saveTrain(in: sut).id)

        // When
        try await sut.deleteAll()

        // Then
        #expect(await sut.lastDeletedExpense() == nil)
    }

    // MARK: - Totals

    @Test
    func totalsByCurrency_addsUpEveryMonthBeforeTheEnd() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await save(10, on: try day(2024, 2, 1), in: sut)
        try await save(5, on: try day(2026, 11, 28), in: sut)
        try await save(99, on: try day(2026, 11, 29), in: sut)
        try await save(
            12,
            on: try day(2025, 3, 2),
            currencyCode: "EUR",
            in: sut
        )

        // When
        let totals: [String: Decimal] = try await sut.totalsByCurrency(
            before: try day(2026, 11, 29, hour: 0),
            categoryID: nil
        )

        // Then
        #expect(totals == ["USD": 15, "EUR": 12])
    }

    @Test
    func totalsByCurrency_addsUpOnlyTheCategory() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let groceries: ExpenseCategory = try await sut.category(.groceries)
        let other: ExpenseCategory = try await sut.category(.other)
        try await save(
            10,
            on: try day(2026, 11, 3),
            categoryID: groceries.id,
            in: sut
        )
        try await save(5, on: try day(2026, 11, 3), in: sut)
        let end: Date = try day(2026, 11, 29)

        // When
        let groceriesTotals: [String: Decimal] = try await sut.totalsByCurrency(before: end, categoryID: groceries.id)
        let otherTotals: [String: Decimal] = try await sut.totalsByCurrency(before: end, categoryID: other.id)

        // Then
        #expect(groceriesTotals == ["USD": 10])
        #expect(otherTotals == ["USD": 5])
    }

    @Test
    func dailyTotals_addUpEachDayInOneCurrencyOldestFirst() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await sut.save(
            ExpenseDraft(
                title: "Test",
                amount: Decimal(string: "0.1"),
                currencyCode: "USD",
                date: day(2026, 11, 3, hour: 9)
            )
        )
        try await sut.save(
            ExpenseDraft(
                title: "Test",
                amount: Decimal(string: "0.2"),
                currencyCode: "USD",
                date: day(2026, 11, 3, hour: 20)
            )
        )
        try await sut.save(
            ExpenseDraft(
                title: "Test",
                amount: 10,
                currencyCode: "USD",
                date: day(2026, 11, 1)
            )
        )
        try await sut.save(
            ExpenseDraft(
                title: "Test",
                amount: 99,
                currencyCode: "EUR",
                date: day(2026, 11, 3)
            )
        )

        // When
        let totals: [DailyTotal] = try await sut.dailyTotals(in: november2026(), currencyCode: "USD")

        // Then
        let expected: [DailyTotal] = [
            DailyTotal(day: try day(2026, 11, 1, hour: 0), total: 10),
            DailyTotal(day: try day(2026, 11, 3, hour: 0), total: try #require(Decimal(string: "0.3"))),
        ]
        #expect(totals == expected)
    }

    @Test
    func categoryTotals_areBiggestFirstWithUncategorisedAsOther() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let food: ExpenseCategory = try await sut.category(.foodAndDining)
        try await sut.save(
            ExpenseDraft(
                title: "Test",
                amount: 30,
                currencyCode: "USD",
                date: day(2026, 11, 2),
                categoryID: food.id
            )
        )
        try await sut.save(
            ExpenseDraft(
                title: "Test",
                amount: 20,
                currencyCode: "USD",
                date: day(2026, 11, 3),
                categoryID: food.id
            )
        )
        try await sut.save(
            ExpenseDraft(
                title: "Test",
                amount: 5,
                currencyCode: "USD",
                date: day(2026, 11, 4)
            )
        )

        // When
        let totals: [CategoryTotal] = try await sut.categoryTotals(in: november2026(), currencyCode: "USD")

        // Then
        #expect(totals.map(\.category.name) == ["Food & Dining", "Other"])
        #expect(totals.map(\.total) == [50, 5])
        #expect(totals.map(\.count) == [2, 1])
    }

    // MARK: - Duplicates

    @Test
    func possibleDuplicates_findsARecentExpenseWithSameAmountAndPlace() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let dinner: Expense = try await saveDinner(in: sut)
        let draft: ExpenseDraft = ExpenseDraft(
            title: "Test",
            amount: 42.5,
            currencyCode: "USD",
            place: "sakura sushi "
        )

        // When
        let duplicates: [Expense] = try await sut.possibleDuplicates(of: draft)

        // Then
        #expect(duplicates.map(\.id) == [dinner.id])
    }

    @Test
    func possibleDuplicates_isEmpty_whenAmountDiffers() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveDinner(in: sut)
        let draft: ExpenseDraft = ExpenseDraft(
            title: "Test",
            amount: 40,
            currencyCode: "USD",
            place: "Sakura Sushi"
        )

        // When
        let duplicates: [Expense] = try await sut.possibleDuplicates(of: draft)

        // Then
        #expect(duplicates.isEmpty)
    }

    @Test
    func possibleDuplicates_isEmpty_whenPlaceDiffers() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveDinner(in: sut)
        let draft: ExpenseDraft = ExpenseDraft(
            title: "Test",
            amount: 42.5,
            currencyCode: "USD",
            place: "Ramen Bar"
        )

        // When
        let duplicates: [Expense] = try await sut.possibleDuplicates(of: draft)

        // Then
        #expect(duplicates.isEmpty)
    }

    @Test
    func possibleDuplicates_isEmpty_whenDraftHasNoAmount() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        try await saveDinner(in: sut)
        let draft: ExpenseDraft = ExpenseDraft(title: "Test", place: "Sakura Sushi")

        // When
        let duplicates: [Expense] = try await sut.possibleDuplicates(of: draft)

        // Then
        #expect(duplicates.isEmpty)
    }

    // MARK: - Change stream

    @Test
    func save_sendsAnExpensesChange() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        var changes: AsyncStream<Set<StoreChange>>.Iterator = await sut.changes().makeAsyncIterator()

        // When
        try await sut.save(ExpenseDraft(title: "Test", amount: 5))

        // Then
        #expect(await changes.next() == [.expenses])
    }

    @Test
    func update_sendsAnExpensesChange() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let saved: Expense = try await sut.save(ExpenseDraft(title: "Test", amount: 5))
        var changes: AsyncStream<Set<StoreChange>>.Iterator = await sut.changes().makeAsyncIterator()

        // When
        try await sut.update(saved.id, with: ExpenseDraft(title: "Test", amount: 6))

        // Then
        #expect(await changes.next() == [.expenses])
    }

    @Test
    func delete_sendsAnExpensesChange() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let saved: Expense = try await sut.save(ExpenseDraft(title: "Test", amount: 5))
        var changes: AsyncStream<Set<StoreChange>>.Iterator = await sut.changes().makeAsyncIterator()

        // When
        try await sut.delete(saved.id)

        // Then
        #expect(await changes.next() == [.expenses])
    }

    @Test
    func createCategory_sendsTheChangeToEveryListener() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        var first: AsyncStream<Set<StoreChange>>.Iterator = await sut.changes().makeAsyncIterator()
        var second: AsyncStream<Set<StoreChange>>.Iterator = await sut.changes().makeAsyncIterator()

        // When
        try await sut.createCategory(name: "Pets", symbolName: "pawprint")

        // Then
        #expect(await first.next() == [.categories])
        #expect(await second.next() == [.categories])
    }

    // MARK: - Helpers

    private func save(
        _ amount: Decimal,
        on date: Date,
        currencyCode: String = "USD",
        categoryID: ExpenseCategory.ID? = nil,
        in store: SwiftDataStore
    ) async throws {
        try await store.save(
            ExpenseDraft(
                title: "Test",
                amount: amount,
                currencyCode: currencyCode,
                date: date,
                categoryID: categoryID
            )
        )
    }

    @discardableResult
    private func saveDinner(in store: SwiftDataStore) async throws -> Expense {
        try await store.save(
            ExpenseDraft(
                title: "Dinner",
                amount: 42.5,
                currencyCode: "USD",
                place: "Sakura Sushi"
            )
        )
    }

    private func saveTrain(in store: SwiftDataStore) async throws -> Expense {
        let travel: ExpenseCategory = try await store.category(.travel)
        return try await store.save(
            ExpenseDraft(
                title: "Train",
                amount: 27,
                place: "Station",
                categoryID: travel.id
            )
        )
    }

    // Dinner at Sakura Sushi (Food & Dining), coffee with "Café" in its
    // notes, and a bus ride with neither.
    private func saveSearchSamples(in store: SwiftDataStore) async throws {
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
    }
}
