import MobileDesignSystem
import SwiftUI

struct VoiceListeningStepView: View {
    let viewModel: VoiceViewModel
    let onTypeInstead: () -> Void

    // With the sheet's own top inset and the home indicator, this makes the
    // sheet as tall as the ListeningSheet artboard (452 pt on an 844 pt screen).
    // The other steps use it too, so the sheet doesn't jump between them.
    static let minHeight: CGFloat = 390

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VoiceStepHeaderView(title: .voiceListeningTitle)
            transcript
                .padding(.top, 22)
            VoiceWaveformView(levels: viewModel.audioLevels)
                .padding(.top, 22)
            Spacer(minLength: 24)
            controls
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, minHeight: Self.minHeight, alignment: .topLeading)
    }

    // MARK: - Pieces

    private var transcript: some View {
        let settled: AttributedString = AttributedString(viewModel.transcript.settledText)
        var inProgress: AttributedString = AttributedString(viewModel.transcript.inProgressText)
        inProgress.foregroundColor = .tertiaryLabel
        let separator: AttributedString = settled.characters.isEmpty || inProgress.characters.isEmpty ? "" : " "
        return VoiceTranscriptTextView(text: settled + separator + inProgress)
    }

    private var controls: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                typeInsteadButton
                    .frame(maxWidth: .infinity, alignment: .leading)
                stopButton
                VoiceOnDeviceLabelView()
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            VStack(spacing: 20) {
                stopButton
                typeInsteadButton
                VoiceOnDeviceLabelView()
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var typeInsteadButton: some View {
        GlassButton(String(localized: .voiceListeningTypeInstead)) {
            onTypeInstead()
        }
    }

    private var stopButton: some View {
        AccentIconButton(
            systemName: "stop.fill",
            accessibilityLabel: String(localized: .voiceListeningStop),
            size: 76
        ) {
            viewModel.onUserDidTapStop()
        }
        .background {
            Circle()
                .fill(.accentHalo)
                .padding(-9)
        }
    }
}

#Preview("Light") {
    PreviewStoreView {
        VoiceViewModelPreviewView { viewModel in
            VoiceListeningStepView(viewModel: viewModel, onTypeInstead: {})
        }
    }
}

#Preview("Dark") {
    PreviewStoreView {
        VoiceViewModelPreviewView { viewModel in
            VoiceListeningStepView(viewModel: viewModel, onTypeInstead: {})
        }
    }
    .preferredColorScheme(.dark)
}

#Preview("Nothing heard yet") {
    PreviewStoreView {
        VoiceViewModelPreviewView(
            transcript: .empty,
            audioLevels: []
        ) { viewModel in
            VoiceListeningStepView(viewModel: viewModel, onTypeInstead: {})
        }
    }
}

#Preview("Largest text") {
    PreviewStoreView {
        VoiceViewModelPreviewView { viewModel in
            VoiceListeningStepView(viewModel: viewModel, onTypeInstead: {})
        }
    }
    .dynamicTypeSize(.accessibility3)
}
