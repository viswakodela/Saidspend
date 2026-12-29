import MobileDesignSystem
import SwiftUI

/// A speech bubble with the mic and an example of what to say.
struct SpokenExampleView: View {
    @ScaledMetric(relativeTo: .subheadline) private var micSize: CGFloat = 32

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "mic")
                .textStyle(.subheadline(color: .onAccent))
                .frame(width: micSize, height: micSize)
                .background(.accentGradient, in: .circle)
                .accessibilityHidden(true)
            Text(.onboardingExamplePhrase)
                .textStyle(.subheadline(color: .label))
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .background {
            bubble
                .fill(.secondarySystemBackground)
                .strokeBorder(.opaqueSeparator, lineWidth: 1)
        }
    }

    // MARK: - Pieces

    // The small corner makes it a speech bubble, which CardBase can't draw.
    private var bubble: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: 20,
            bottomLeadingRadius: 6,
            bottomTrailingRadius: 20,
            topTrailingRadius: 20
        )
    }
}

#Preview("Light") {
    SpokenExampleView()
        .padding()
        .background(Color.systemBackground)
}

#Preview("Dark") {
    SpokenExampleView()
        .padding()
        .background(Color.systemBackground)
        .preferredColorScheme(.dark)
}
