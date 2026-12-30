import Foundation
import SaidspendModels

public protocol CategoryRepository: Sendable {
    func categories() async throws -> [ExpenseCategory]
    @discardableResult
    func createCategory(name: String, symbolName: String) async throws -> ExpenseCategory
    @discardableResult
    func updateCategory(
        _ id: ExpenseCategory.ID,
        name: String,
        symbolName: String
    ) async throws -> ExpenseCategory
    /// How many expenses are in this category, of any date and currency.
    func expenseCount(inCategory id: ExpenseCategory.ID) async throws -> Int
    func deleteCategory(_ id: ExpenseCategory.ID) async throws
    func seedDefaults() async throws
}
