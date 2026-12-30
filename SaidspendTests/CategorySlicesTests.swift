import Foundation
import SaidspendRepository
import SaidspendTestSupport
import Testing
@testable import Saidspend

@Suite("Category slices", .tags(.home))
struct CategorySlicesTests {
    @Test
    func init_sortsLargestFirst_andDropsCategoriesWithNoSpending() {
        // When
        let sut: CategorySlices = makeSUT(
            amountsSpent: [
                ("Transport", 20),
                ("Groceries", 60),
                ("Health", 0),
                ("Food & Dining", 20),
            ]
        )

        // Then
        #expect(sut.slices.map(\.categoryName) == ["Groceries", "Transport", "Food & Dining"])
        #expect(sut.slices.map(\.shareOfTotalSpent) == [0.6, 0.2, 0.2])
        #expect(sut.totalSpent == 100)
    }

    @Test
    func init_isEmpty_whenNothingWasSpent() {
        // When
        let sut: CategorySlices = makeSUT(amountsSpent: [("Groceries", 0)])

        // Then
        #expect(sut.slices.isEmpty)
        #expect(sut.totalSpent == 0)
    }

    @Test
    func init_keepsSixCategoriesAsTheyAre() {
        // When
        let sut: CategorySlices = makeSUT(
            amountsSpent: [
                ("A", 60),
                ("B", 50),
                ("C", 40),
                ("D", 30),
                ("E", 20),
                ("F", 10),
            ]
        )

        // Then
        #expect(sut.slices.map(\.categoryName) == ["A", "B", "C", "D", "E", "F"])
    }

    @Test
    func init_putsOtherLast_whenSixCategoriesOrFewer() {
        // When
        let sut: CategorySlices = makeSUT(
            amountsSpent: [
                ("A", 20),
                ("B", 10),
            ],
            spentOnOther: 50
        )

        // Then
        #expect(sut.slices.map(\.categoryName) == ["A", "B", "Other"])
        #expect(sut.slices.map(\.shareOfTotalSpent) == [0.25, 0.125, 0.625])
    }

    @Test
    func init_mergesTheRestIntoOther_whenMoreThanSixCategories() {
        // When
        let sut: CategorySlices = makeSUT(
            amountsSpent: [
                ("A", 70),
                ("B", 60),
                ("C", 50),
                ("D", 40),
                ("E", 30),
                ("F", 20),
                ("G", 10),
            ],
            spentOnOther: 5
        )

        // Then
        #expect(sut.slices.map(\.categoryName) == ["A", "B", "C", "D", "E", "Other"])
        #expect(sut.slices.last?.amountSpent == 35)
    }

    @Test
    func init_putsOtherLast_evenWhenItIsTheLargest() {
        // When
        let sut: CategorySlices = makeSUT(
            amountsSpent: [
                ("A", 60),
                ("B", 50),
                ("C", 40),
                ("D", 30),
                ("E", 20),
                ("F", 10),
            ],
            spentOnOther: 100
        )

        // Then
        #expect(sut.slices.map(\.categoryName) == ["A", "B", "C", "D", "E", "Other"])
        #expect(sut.slices.last?.amountSpent == 110)
    }

    // MARK: - Helpers

    private func makeSUT(
        amountsSpent: [(categoryName: String, amountSpent: Decimal)],
        spentOnOther: Decimal? = nil
    ) -> CategorySlices {
        var categoryTotals: [CategoryTotal] = amountsSpent.enumerated().map { index, item in
            CategoryTotal(
                category: ExpenseCategory(
                    name: item.categoryName,
                    symbolName: "tag",
                    sortOrder: index
                ),
                total: item.amountSpent,
                count: 1
            )
        }
        if let spentOnOther {
            let otherCategory: ExpenseCategory = ExpenseCategory(
                name: "Other",
                symbolName: "ellipsis",
                sortOrder: 99,
                builtIn: .other
            )
            categoryTotals.append(
                CategoryTotal(
                    category: otherCategory,
                    total: spentOnOther,
                    count: 1
                )
            )
        }
        return CategorySlices(categoryTotals: categoryTotals)
    }
}
