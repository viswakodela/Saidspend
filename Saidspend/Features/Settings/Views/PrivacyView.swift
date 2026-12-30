import MobileDesignSystem
import SaidspendSharedUI
import SwiftUI

struct PrivacyView: View {
    var body: some View {
        List {
            Group {
                row(.privacyExpensesTitle, message: .privacyExpensesMessage)
                row(.privacyVoiceTitle, message: .privacyVoiceMessage)
                row(.privacyModelTitle, message: .privacyModelMessage)
                row(.privacyTrackingTitle, message: .privacyTrackingMessage)
            }
            .listRowBackground(Color.secondarySystemGroupedBackground)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .softTopScrollEdge()
        .background(Color.systemBackground)
        .navigationTitle(String(localized: .privacyTitle))
        .navigationBarTitleDisplayMode(.large)
        .toolbar(.hidden, for: .tabBar)
    }

    // MARK: - Pieces

    private func row(
        _ title: LocalizedStringResource,
        message: LocalizedStringResource
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .textStyle(.headline())
            Text(message)
                .textStyle(.callout(color: .secondaryLabel))
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    NavigationStack {
        PrivacyView()
    }
}

#Preview("Dark") {
    NavigationStack {
        PrivacyView()
    }
    .preferredColorScheme(.dark)
}
