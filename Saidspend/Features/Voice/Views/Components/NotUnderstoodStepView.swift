import CoreVoice
import MobileDesignSystem
import SaidspendPreviews
import SwiftUI

/// The voice sheet's step when nothing usable was heard, such as Stop before any words
/// or only "…umm, the thing at the…". Suggests what to say, with Try again and Type instead.
struct NotUnderstoodStepView: View {
    let viewModel: VoiceViewModel
    let onTypeInstead: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Text(.voiceNotUnderstoodPrompt)
                .textStyle(.title1())
                .padding(.top, 18)
            if !viewModel.transcript.isEmpty {
                Text(.voiceConfirmQuote(viewModel.transcript.fullText))
                    .textStyle(.callout(color: .tertiaryLabel))
                    .italic()
                    .padding(.top, 10)
            }
            examples
                .padding(.top, 14)
            Spacer(minLength: 24)
            controls
            Text(.voiceNotUnderstoodSilenceHint)
                .textStyle(.caption2(color: .secondaryLabel))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 12)
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, minHeight: ListeningStepView.minHeight, alignment: .topLeading)
    }

    // MARK: - Pieces

    private var header: some View {
        HStack(spacing: 8) {
            Circle()
                .strokeBorder(.label, lineWidth: 2)
                .frame(width: 8, height: 8)
                .accessibilityHidden(true)
            Text(.voiceNotUnderstoodTitle)
                .textStyle(.caption2(lineLimit: 1))
        }
        .accessibilityAddTraits(.isHeader)
    }

    // Side by side when they fit, stacked at large text sizes.
    private var examples: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) {
                exampleChip(.voiceNotUnderstoodExampleLunch)
                exampleChip(.voiceNotUnderstoodExampleGas)
            }
            VStack(alignment: .leading, spacing: 6) {
                exampleChip(.voiceNotUnderstoodExampleLunch)
                exampleChip(.voiceNotUnderstoodExampleGas)
            }
        }
    }

    private func exampleChip(_ text: LocalizedStringResource) -> some View {
        Text(text)
            .textStyle(.caption1())
            .padding(.vertical, 7)
            .padding(.horizontal, 11)
            .background {
                CardBase(style: .standard, cornerRadius: 16) {
                    Color.clear
                }
            }
    }

    private var controls: some View {
        ViewThatFits(in: .horizontal) {
            // Fixed sizes stop the buttons from truncating, so large text falls back to the stack.
            HStack {
                typeInsteadButton
                    .fixedSize()
                    .frame(maxWidth: .infinity, alignment: .leading)
                tryAgainButton
                    .fixedSize()
                // Balances the row, so Try again stays in the middle.
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: 1)
            }
            VStack(spacing: 20) {
                tryAgainButton
                typeInsteadButton
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var typeInsteadButton: some View {
        GlassButton(String(localized: .voiceListeningTypeInstead)) {
            onTypeInstead()
        }
    }

    private var tryAgainButton: some View {
        VStack(spacing: 8) {
            AccentIconButton(
                systemName: "mic",
                accessibilityLabel: String(localized: .voiceNotUnderstoodTryAgain),
                size: 72
            ) {
                viewModel.onUserDidTapTryAgain()
            }
            Text(.voiceNotUnderstoodTryAgain)
                .textStyle(.caption2(lineLimit: 1))
                .accessibilityHidden(true)
        }
    }
}

#if DEBUG
#Preview("Light") {
    PreviewStoreView {
        VoiceViewModelPreviewView(
            step: .notUnderstood,
            transcript: Transcript(settledText: "…umm, the thing at the…", inProgressText: "")
        ) { viewModel in
            NotUnderstoodStepView(viewModel: viewModel, onTypeInstead: {})
        }
    }
}

#Preview("Dark") {
    PreviewStoreView {
        VoiceViewModelPreviewView(
            step: .notUnderstood,
            transcript: Transcript(settledText: "…umm, the thing at the…", inProgressText: "")
        ) { viewModel in
            NotUnderstoodStepView(viewModel: viewModel, onTypeInstead: {})
        }
    }
    .preferredColorScheme(.dark)
}

#Preview("Nothing heard") {
    PreviewStoreView {
        VoiceViewModelPreviewView(step: .notUnderstood, transcript: .empty) { viewModel in
            NotUnderstoodStepView(viewModel: viewModel, onTypeInstead: {})
        }
    }
}

#Preview("Largest text") {
    PreviewStoreView {
        VoiceViewModelPreviewView(step: .notUnderstood, transcript: .empty) { viewModel in
            NotUnderstoodStepView(viewModel: viewModel, onTypeInstead: {})
        }
    }
    .dynamicTypeSize(.accessibility3)
}
#endif
