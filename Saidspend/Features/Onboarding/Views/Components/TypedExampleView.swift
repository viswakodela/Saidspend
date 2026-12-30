import MobileDesignSystem
import SaidspendShared
import SwiftUI

/// A small filled-in form, for phones where voice can't work.
struct TypedExampleView: View {
    var body: some View {
        CardBase(style: .standard, cornerRadius: 20) {
            VStack(spacing: 0) {
                row(CommonStrings.manualEntryAmount, value: .onboardingExampleAmount)
                divider
                row(CommonStrings.manualEntryWhat, value: .onboardingExampleName)
                divider
                row(CommonStrings.manualEntryWhere, value: .onboardingExamplePlace)
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Pieces

    private var divider: some View {
        Rectangle()
            .fill(Color.separator)
            .frame(height: 1)
    }

    private func row(
        _ label: LocalizedStringResource,
        value: LocalizedStringResource
    ) -> some View {
        HStack(spacing: 12) {
            Text(label)
                .textStyle(.footnote(color: .secondaryLabel))
            Spacer(minLength: 0)
            Text(value)
                .textStyle(.subheadline(color: .label))
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 6)
        .frame(minHeight: 42)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    TypedExampleView()
        .padding()
        .background(Color.systemBackground)
}

#Preview("Dark") {
    TypedExampleView()
        .padding()
        .background(Color.systemBackground)
        .preferredColorScheme(.dark)
}
