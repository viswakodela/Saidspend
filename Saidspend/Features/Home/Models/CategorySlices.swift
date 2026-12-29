import Foundation
import SaidspendRepository
import SaidspendShared

/// The slices of Home's donut chart for the chosen week, month or year.
struct CategorySlices: Hashable {
    /// One slice: a category and how much of the spending went to it.
    struct Slice: Identifiable, Hashable {
        /// The category's name, such as Groceries. The Other slice uses Other's name.
        let categoryName: String

        /// How much was spent in this category, in the device's currency.
        let amountSpent: Decimal

        /// This slice's part of all spending, from 0 to 1. 0.25 means a quarter.
        let shareOfTotalSpent: Double

        var id: String {
            categoryName
        }
    }

    /// The donut has six colours, so it never shows more than six slices.
    static let mostSlicesShown: Int = 6

    /// Every category with spending, largest first, with Other always last.
    /// With more than six, the five largest stay and the rest join the Other slice.
    /// Empty when nothing was spent.
    let slices: [Slice]

    /// Everything spent across all the slices.
    let totalSpent: Decimal

    init(categoryTotals: [CategoryTotal]) {
        // Drops categories with nothing spent, then sorts largest first with Other moved to the end.
        let categoriesWithSpending: [CategoryTotal] = categoryTotals
            .filter { $0.total > 0 }
            .sorted { first, second in
                if first.category.isOther != second.category.isOther {
                    return second.category.isOther
                }
                return first.total > second.total
            }
        let totalSpent: Decimal = categoriesWithSpending.reduce(Decimal.zero) { $0 + $1.total }
        self.totalSpent = totalSpent
        guard totalSpent > 0 else {
            slices = []
            return
        }
        guard categoriesWithSpending.count > Self.mostSlicesShown else {
            slices = categoriesWithSpending.map { Self.slice(for: $0, totalSpent: totalSpent) }
            return
        }
        slices = Self.largestFiveAndOther(categoriesWithSpending, totalSpent: totalSpent)
    }

    // Other holds every smaller category plus anything already filed under Other.
    private static func largestFiveAndOther(
        _ categoriesLargestFirst: [CategoryTotal],
        totalSpent: Decimal
    ) -> [Slice] {
        let largestFive: [CategoryTotal] = Array(
            categoriesLargestFirst
                .filter { !$0.category.isOther }
                .prefix(mostSlicesShown - 1)
        )
        let spentOnLargestFive: Decimal = largestFive.reduce(Decimal.zero) { $0 + $1.total }
        let otherCategoryName: String = categoriesLargestFirst
            .first(where: \.category.isOther)?
            .category.name ?? BuiltInCategory.other.name
        let otherSlice: Slice = slice(
            categoryName: otherCategoryName,
            amountSpent: totalSpent - spentOnLargestFive,
            totalSpent: totalSpent
        )
        return largestFive.map { slice(for: $0, totalSpent: totalSpent) } + [otherSlice]
    }

    private static func slice(for categoryTotal: CategoryTotal, totalSpent: Decimal) -> Slice {
        slice(
            categoryName: categoryTotal.category.name,
            amountSpent: categoryTotal.total,
            totalSpent: totalSpent
        )
    }

    private static func slice(
        categoryName: String,
        amountSpent: Decimal,
        totalSpent: Decimal
    ) -> Slice {
        Slice(
            categoryName: categoryName,
            amountSpent: amountSpent,
            shareOfTotalSpent: (amountSpent / totalSpent).doubleValue
        )
    }
}
