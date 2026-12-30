import Foundation
import OSLog
import SaidspendRepository

// Makes a new category, or changes one of your own when it's given a `category`.
@Observable
public final class CategoryFormViewModel {
    // MARK: - State

    public var name: String
    public private(set) var symbol: CategorySymbol

    /// True while the alert that asks before discarding is showing.
    public var isConfirmingDiscard: Bool = false
    public var isShowingSaveError: Bool = false

    private(set) var isSaving: Bool = false
    private var existingNames: [String] = []

    /// True once anything differs from how the sheet opened, so swiping it down asks first.
    public var hasChanges: Bool {
        name != originalName || symbol != originalSymbol
    }

    public var isEditing: Bool {
        category != nil
    }

    public var canSave: Bool {
        brokenRule == nil && hasChanges && !isSaving
    }

    /// What's wrong with the name, for the red line under it. Nil while it's empty: the button
    /// is off then, which says enough. The field itself stops at the longest name allowed.
    public var nameError: String? {
        switch brokenRule {
        case .duplicateCategoryName:
            String(localized: .newCategoryNameInUse(nameInUse))
        case .categoryNameWithoutLetters:
            String(localized: .newCategoryNameWithoutLetters)
        default:
            nil
        }
    }

    // MARK: - Dependencies

    private let repositories: Repositories
    private let category: ExpenseCategory?
    private let originalName: String
    private let originalSymbol: CategorySymbol

    // MARK: - Constants

    private static let logger: Logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Saidspend",
        category: "CategoryForm"
    )

    // MARK: - Init

    public init(repositories: Repositories, category: ExpenseCategory? = nil) {
        self.repositories = repositories
        self.category = category
        originalName = category?.name ?? ""
        originalSymbol = category.flatMap { CategorySymbol(rawValue: $0.symbolName) } ?? .tag
        name = originalName
        symbol = originalSymbol
    }

    // MARK: - Entry point

    public func onViewAppear() async {
        do {
            // Its own name isn't taken, so "pets" can become "Pets".
            existingNames = try await repositories.categories.categories()
                .filter { $0.id != category?.id }
                .map(\.name)
        } catch {
            Self.logger.error("The categories couldn't load: \(error)")
        }
    }

    // MARK: - User actions

    public func onUserDidSelectSymbol(_ systemName: String) {
        guard let symbol = CategorySymbol(rawValue: systemName) else {
            return
        }
        self.symbol = symbol
    }

    public func onUserDidAttemptDismiss() {
        isConfirmingDiscard = true
    }

    /// Returns the category once it's stored, so the view can pass it on and close.
    public func onUserDidTapSave() async -> ExpenseCategory? {
        guard canSave else {
            return nil
        }
        isSaving = true
        defer {
            isSaving = false
        }
        do {
            if let category {
                return try await repositories.categories.updateCategory(
                    category.id,
                    name: name,
                    symbolName: symbol.systemName
                )
            }
            return try await repositories.categories.createCategory(
                name: name,
                symbolName: symbol.systemName
            )
        } catch {
            Self.logger.error("The category couldn't be saved: \(error)")
            isShowingSaveError = true
            return nil
        }
    }

    // MARK: - Name rules

    private var brokenRule: RepositoryError? {
        do {
            try CategoryName(name).validate(against: existingNames)
            return nil
        } catch {
            return error as? RepositoryError
        }
    }

    // The category that has the name already, as it's written: "groceries" gives "Groceries".
    private var nameInUse: String {
        let typedName: CategoryName = CategoryName(name)
        return existingNames.first { typedName.matches(CategoryName($0)) } ?? typedName.text
    }
}
