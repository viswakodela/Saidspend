import Foundation
import OSLog
import SaidspendRepository

@Observable
final class CategoryFormViewModel {
    // MARK: - State

    var name: String = ""
    private(set) var symbol: CategorySymbol = .tag

    /// True while the "Discard this category?" alert is showing.
    var isConfirmingDiscard: Bool = false
    var isShowingSaveError: Bool = false

    private(set) var isSaving: Bool = false
    private var existingNames: [String] = []

    /// True once anything differs from how the sheet opened, so swiping it down asks first.
    var hasChanges: Bool {
        !name.isEmpty || symbol != .tag
    }

    var canCreate: Bool {
        brokenRule == nil && !isSaving
    }

    /// What's wrong with the name, for the red line under it. Nil while it's empty: Create is
    /// off then, which says enough. The field itself stops at the longest name allowed.
    var nameError: String? {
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

    // MARK: - Constants

    private static let logger: Logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Saidspend",
        category: "CategoryForm"
    )

    // MARK: - Init

    init(repositories: Repositories) {
        self.repositories = repositories
    }

    // MARK: - Entry point

    func onViewAppear() async {
        do {
            existingNames = try await repositories.categories.categories().map(\.name)
        } catch {
            Self.logger.error("The categories couldn't load: \(error)")
        }
    }

    // MARK: - User actions

    func onUserDidSelectSymbol(_ systemName: String) {
        guard let symbol = CategorySymbol(rawValue: systemName) else {
            return
        }
        self.symbol = symbol
    }

    func onUserDidAttemptDismiss() {
        isConfirmingDiscard = true
    }

    /// Returns the new category once it's stored, so the view can pass it on and close.
    func onUserDidTapCreate() async -> ExpenseCategory? {
        guard canCreate else {
            return nil
        }
        isSaving = true
        defer {
            isSaving = false
        }
        do {
            return try await repositories.categories.createCategory(
                name: name,
                symbolName: symbol.systemName
            )
        } catch {
            Self.logger.error("The category couldn't be created: \(error)")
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
