import Foundation

public protocol CategoryRepository: Sendable {
    func categories() async throws -> [ExpenseCategory]
    @discardableResult
    func createCategory(name: String, symbolName: String) async throws -> ExpenseCategory
    @discardableResult
    func renameCategory(_ id: ExpenseCategory.ID, to name: String) async throws -> ExpenseCategory
    func deleteCategory(_ id: ExpenseCategory.ID) async throws
    func seedDefaults() async throws
}
