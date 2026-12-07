import MobileDesignSystem
import SwiftUI

/// The top row of the voice sheet: the step's name with a dot, and the
/// "Swipe down to cancel" hint. For example: "● LISTENING" on Listening, and
/// "● UNDERSTANDING…" with a pulsing dot on Understanding.
struct VoiceStepHeaderView: View {
    let title: LocalizedStringResource
    var isDotPulsing: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // At large text sizes the rows don't fit side by side, so they stack.
        ViewThatFits(in: .horizontal) {
            HStack {
                titleLabel
                Spacer(minLength: 8)
                swipeToCancelHint(lineLimit: 1)
            }
            VStack(alignment: .leading, spacing: 6) {
                titleLabel
                swipeToCancelHint(lineLimit: nil)
            }
        }
    }

    // MARK: - Pieces

    private var titleLabel: some View {
        HStack(spacing: 8) {
            dot
            Text(title)
                .textStyle(.caption2(lineLimit: 1))
        }
    }

    @ViewBuilder
    private var dot: some View {
        let circle: some View = Circle()
            .fill(.accentGradient)
            .frame(width: 8, height: 8)
            .accessibilityHidden(true)
        if isDotPulsing && !reduceMotion {
            circle
                .phaseAnimator([1.0, 0.3]) { content, opacity in
                    content.opacity(opacity)
                } animation: { _ in
                    .easeInOut(duration: 0.8)
                }
        } else {
            circle
        }
    }

    private func swipeToCancelHint(lineLimit: Int?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "arrow.down")
                .accessibilityHidden(true)
            Text(.voiceSwipeToCancel)
        }
        .textStyle(.caption2(color: .secondaryLabel, lineLimit: lineLimit))
    }
}

#Preview("Light") {
    VoiceStepHeaderView(title: .voiceListeningTitle)
        .padding()
}

#Preview("Dark") {
    VoiceStepHeaderView(title: .voiceUnderstandingTitle, isDotPulsing: true)
        .padding()
        .preferredColorScheme(.dark)
}
