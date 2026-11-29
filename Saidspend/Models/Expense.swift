import Foundation
import SwiftData

/// One expense, added by hand or by voice.
///
/// CloudKit rules (see AGENTS.md): every stored property has a default or is
/// optional, the relationship is optional, and nothing is `.unique`.
@Model
final class Expense {
    /// Stable identity for exports and de-duplication. Not unique-constrained,
    /// because CloudKit does not support unique constraints.
    var id: UUID = UUID()

    /// "What": a short title such as "Dinner".
    var title: String = ""

    /// Always `Decimal`, never `Double`, so cents stay exact.
    var amount: Decimal = 0

    /// ISO 4217 code captured when the expense was saved, so old totals stay
    /// correct if the device region changes later.
    var currencyCode: String = ""

    /// "Where": plain-text place or merchant, such as "Sakura Sushi".
    var place: String = ""

    /// When the money was spent. Resolved from phrases like "on Tuesday".
    var date: Date = Date.now

    var notes: String = ""

    /// Backing storage for `source`. Stored as a plain string so the
    /// CloudKit schema stays a simple string field.
    var sourceRawValue: String = ExpenseSource.manual.rawValue

    /// The transcript, for expenses added by voice. Shown on the detail screen.
    var spokenText: String?

    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now

    /// Optional, as CloudKit requires. `nil` is treated as Other in the UI.
    var category: Category?

    var source: ExpenseSource {
        get { ExpenseSource(rawValue: sourceRawValue) ?? .manual }
        set { sourceRawValue = newValue.rawValue }
    }

    init(
        title: String,
        amount: Decimal,
        currencyCode: String = Locale.current.currency?.identifier ?? "USD",
        place: String = "",
        date: Date = .now,
        notes: String = "",
        category: Category? = nil,
        source: ExpenseSource = .manual,
        spokenText: String? = nil
    ) {
        self.title = title
        self.amount = amount
        self.currencyCode = currencyCode
        self.place = place
        self.date = date
        self.notes = notes
        self.category = category
        self.sourceRawValue = source.rawValue
        self.spokenText = spokenText
        let now = Date.now
        self.createdAt = now
        self.updatedAt = now
    }
}

/// How an expense was added.
enum ExpenseSource: String, Codable, CaseIterable, Sendable {
    case manual
    case voice
}
