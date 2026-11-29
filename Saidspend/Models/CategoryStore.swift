import Foundation
import SwiftData

/// The rules for categories that the database can't enforce on its own:
/// seeding the built-ins, unique names, and moving expenses to Other on delete.
struct CategoryStore {
    let context: ModelContext

    enum Failure: Error, Equatable {
        case emptyName
        case duplicateName
        case builtInCannotBeChanged
    }

    /// All categories in display order.
    func all() throws -> [Category] {
        try context.fetch(FetchDescriptor<Category>(sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.name)]))
    }

    /// Inserts any missing built-in categories, then merges duplicates.
    /// Safe to call on every launch.
    func seedDefaults() throws {
        let existingKeys = Set(try all().compactMap(\.builtInKey))
        for builtIn in BuiltInCategory.allCases where !existingKeys.contains(builtIn.rawValue) {
            context.insert(Category(name: builtIn.name, symbolName: builtIn.symbolName, sortOrder: builtIn.sortOrder, builtIn: builtIn))
        }
        try mergeDuplicateBuiltIns()
        try context.save()
    }

    /// When iCloud sync is on, two devices that both seeded the defaults end up
    /// with two of each built-in. Keeps the oldest of each, moves the others'
    /// expenses onto it, and deletes the rest.
    func mergeDuplicateBuiltIns() throws {
        let builtIns = try all().filter(\.isBuiltIn)
        let byKey = Dictionary(grouping: builtIns, by: { $0.builtInKey! })
        for (_, copies) in byKey where copies.count > 1 {
            let sorted = copies.sorted { ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString) }
            let keeper = sorted[0]
            for duplicate in sorted.dropFirst() {
                for expense in duplicate.expenses ?? [] {
                    expense.category = keeper
                }
                context.delete(duplicate)
            }
        }
    }

    /// The Other category, created if it's somehow missing.
    func other() throws -> Category {
        let key = BuiltInCategory.other.rawValue
        var descriptor = FetchDescriptor<Category>(predicate: #Predicate { $0.builtInKey == key })
        descriptor.fetchLimit = 1
        if let other = try context.fetch(descriptor).first {
            return other
        }
        let other = Category(name: BuiltInCategory.other.name, symbolName: BuiltInCategory.other.symbolName, sortOrder: BuiltInCategory.other.sortOrder, builtIn: .other)
        context.insert(other)
        return other
    }

    /// Creates a custom category after the existing ones (before Other).
    @discardableResult
    func create(name: String, symbolName: String = "tag") throws -> Category {
        let name = try validated(name, excluding: nil)
        let lastCustomOrder = try all().filter { !$0.isOther }.map(\.sortOrder).max() ?? -1
        let category = Category(name: name, symbolName: symbolName, sortOrder: lastCustomOrder + 1)
        context.insert(category)
        try context.save()
        return category
    }

    /// Renames a custom category. Built-ins keep their names.
    func rename(_ category: Category, to newName: String) throws {
        guard !category.isBuiltIn else { throw Failure.builtInCannotBeChanged }
        category.name = try validated(newName, excluding: category)
        try context.save()
    }

    /// Deletes a custom category and moves its expenses to Other.
    func delete(_ category: Category) throws {
        guard !category.isBuiltIn else { throw Failure.builtInCannotBeChanged }
        let other = try other()
        for expense in category.expenses ?? [] {
            expense.category = other
            expense.updatedAt = .now
        }
        context.delete(category)
        try context.save()
    }

    /// Trims the name and checks it's non-empty and not already used
    /// (ignoring case), since the store can't have a unique constraint.
    private func validated(_ name: String, excluding category: Category?) throws -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw Failure.emptyName }
        let taken = try all().contains { $0 !== category && $0.name.compare(trimmed, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
        guard !taken else { throw Failure.duplicateName }
        return trimmed
    }
}
