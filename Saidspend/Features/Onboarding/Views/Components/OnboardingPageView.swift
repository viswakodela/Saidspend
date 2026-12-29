import MobileDesignSystem
import SwiftUI

/// What every onboarding screen shares: a picture of the idea, then a heading, a message and an
/// optional small note. It scrolls when the text is large or the phone is small.
struct OnboardingPageView<Art: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let title: LocalizedStringResource
    let message: LocalizedStringResource
    var note: LocalizedStringResource? = nil
    @ViewBuilder let art: () -> Art

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                art()
                    .frame(maxWidth: .infinity, minHeight: 300)
                    .padding(.top, 34)
                Text(title)
                    // One line for each half of the heading, except at the largest text sizes.
                    .textStyle(.largeTitle(color: .label, lineLimit: dynamicTypeSize.isAccessibilitySize ? nil : 2))
                    .minimumScaleFactor(0.6)
                    // VoiceOver runs the words on both sides of a line break together.
                    .accessibilityLabel(String(localized: title).replacing("\n", with: " "))
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 30)
                Text(message)
                    .textStyle(.callout(color: .secondaryLabel))
                    .padding(.top, 14)
                if let note {
                    Text(note)
                        .textStyle(.footnote(color: .secondaryLabel))
                        .padding(.top, 12)
                }
            }
            .padding(.bottom, 16)
            .readableWidth()
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}
