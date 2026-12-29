import MobileDesignSystem
import SwiftUI

/// A white card with a small lettered tile, a title and a line under it.
struct PrivacyCardView: View {
    let badge: LocalizedStringResource
    var isAccented: Bool = false
    let title: LocalizedStringResource
    let message: LocalizedStringResource

    var body: some View {
        CardBase(style: .standard, cornerRadius: 18) {
            HStack(alignment: .top, spacing: 14) {
                tile
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .textCase(.uppercase)
                        .textStyle(.subheadline(color: .label))
                        .textDesign(.brand)
                    Text(message)
                        .textStyle(.footnote(color: .secondaryLabel))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Pieces

    private var tile: some View {
        Text(badge)
            .textStyle(.caption2(color: isAccented ? .onAccent : .chartLabel, lineLimit: 1))
            .frame(minWidth: 38, minHeight: 38)
            .background(
                isAccented ? AnyShapeStyle(.accentGradient) : AnyShapeStyle(.inverseBackground),
                in: .rect(cornerRadius: 12)
            )
            .accessibilityHidden(true)
    }
}

#Preview("Light") {
    VStack {
        PrivacyCardView(
            badge: .onboardingOnDeviceBadge,
            isAccented: true,
            title: .onboardingOnDeviceTitle,
            message: .onboardingOnDeviceMessage
        )
        PrivacyCardView(
            badge: .onboardingStorageBadge,
            title: .onboardingStorageTitle,
            message: .onboardingStorageMessage
        )
    }
    .padding()
    .background(Color.systemBackground)
}
