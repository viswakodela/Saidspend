import MobileDesignSystem
import SaidspendRepository
import SaidspendShared
import SwiftUI

/// The dark card with the expense that comes out of the example.
struct ExampleExpenseView: View {
    var body: some View {
        CardBase(style: .inverse, cornerRadius: 20) {
            VStack(alignment: .leading, spacing: 10) {
                nameAndAmount
                tags
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Pieces

    private var nameAndAmount: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                name
                Spacer(minLength: 0)
                amount
            }
            VStack(alignment: .leading, spacing: 4) {
                name
                amount
            }
        }
    }

    private var name: some View {
        Text(.onboardingExampleName)
            .textCase(.uppercase)
            .textStyle(.subheadline(color: .chartLabel))
            .textDesign(.brand)
    }

    private var amount: some View {
        Text(.onboardingExampleAmount)
            .textStyle(.title2(color: .chartLabel))
    }

    // As many tags on each line as fit.
    private var tags: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) {
                categoryTag
                placeTag
                dayTag
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    categoryTag
                    placeTag
                }
                dayTag
            }
            VStack(alignment: .leading, spacing: 6) {
                categoryTag
                placeTag
                dayTag
            }
        }
    }

    private var categoryTag: some View {
        AccentTag(BuiltInCategory.foodAndDining.name, isCapsule: true)
    }

    private var placeTag: some View {
        outlinedTag(.onboardingExamplePlace)
    }

    private var dayTag: some View {
        outlinedTag(CommonStrings.expenseDayToday)
    }

    private func outlinedTag(_ title: LocalizedStringResource) -> some View {
        Text(title)
            .textStyle(.caption2(color: .chartLabel))
            .padding(.vertical, 4)
            .padding(.horizontal, 9)
            .overlay {
                Capsule()
                    .strokeBorder(.chart6, lineWidth: 1)
            }
    }
}

#Preview("Light") {
    ExampleExpenseView()
        .padding()
        .background(Color.systemBackground)
}

#Preview("Dark") {
    ExampleExpenseView()
        .padding()
        .background(Color.systemBackground)
        .preferredColorScheme(.dark)
}
