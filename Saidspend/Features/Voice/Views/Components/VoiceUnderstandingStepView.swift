import MobileDesignSystem
import SwiftUI

/// The voice sheet's step after Stop, while the phone works out the expense from
/// what was said. Shows the whole transcript with a spinner; swiping down cancels.
/// For example: "Spent forty-two fifty on dinner at Sakura Sushi" stays on screen
/// until the Confirm card is ready.
struct VoiceUnderstandingStepView: View {
    let viewModel: VoiceViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VoiceStepHeaderView(title: .voiceUnderstandingTitle, isDotPulsing: true)
            VoiceTranscriptTextView(text: AttributedString(viewModel.transcript.fullText))
                .padding(.top, 22)
            // Takes the waveform's place and height, so nothing below it moves.
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: 48)
                .padding(.top, 22)
            Spacer(minLength: 24)
            VoiceOnDeviceLabelView()
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, minHeight: VoiceListeningStepView.minHeight, alignment: .topLeading)
    }
}

#Preview("Light") {
    PreviewStoreView {
        VoiceViewModelPreviewView(step: .understanding) { viewModel in
            VoiceUnderstandingStepView(viewModel: viewModel)
        }
    }
}

#Preview("Dark") {
    PreviewStoreView {
        VoiceViewModelPreviewView(step: .understanding) { viewModel in
            VoiceUnderstandingStepView(viewModel: viewModel)
        }
    }
    .preferredColorScheme(.dark)
}

#Preview("Largest text") {
    PreviewStoreView {
        VoiceViewModelPreviewView(step: .understanding) { viewModel in
            VoiceUnderstandingStepView(viewModel: viewModel)
        }
    }
    .dynamicTypeSize(.accessibility3)
}
