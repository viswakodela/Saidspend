import MobileDesignSystem
import SwiftUI

struct VoiceListeningStepView: View {
    let viewModel: VoiceViewModel
    let onTypeInstead: () -> Void

    // With the sheet's own top inset and the home indicator, this makes the
    // sheet as tall as the ListeningSheet artboard (452 pt on an 844 pt screen).
    private static let minHeight: CGFloat = 390

    // Four lines of the transcript. A longer one is clipped from the top, so the
    // latest words stay in view while the sheet keeps its size.
    @ScaledMetric(relativeTo: .title) private var transcriptMaxHeight: CGFloat = 136

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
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

    private var header: some View {
        HStack {
            HStack(spacing: 8) {
                Circle()
                    .fill(.accentGradient)
                    .frame(width: 8, height: 8)
                    .accessibilityHidden(true)
                Text(.voiceListeningTitle)
                    .textStyle(.caption2())
            }
            Spacer(minLength: 8)
            HStack(spacing: 6) {
                Image(systemName: "arrow.down")
                    .accessibilityHidden(true)
                Text(.voiceListeningSwipeToCancel)
            }
            .textStyle(.caption2(color: .secondaryLabel, lineLimit: 1))
        }
    }

    private var transcript: some View {
        let settled: AttributedString = AttributedString(viewModel.transcript.settledText)
        var inProgress: AttributedString = AttributedString(viewModel.transcript.inProgressText)
        inProgress.foregroundColor = .tertiaryLabel
        let separator: AttributedString = settled.characters.isEmpty || inProgress.characters.isEmpty ? "" : " "
        return Text(settled + separator + inProgress)
            .textStyle(.title1())
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, maxHeight: transcriptMaxHeight, alignment: .bottomLeading)
            .fixedSize(horizontal: false, vertical: true)
            .clipped()
    }

    private var controls: some View {
        HStack {
            GlassButton(String(localized: .voiceListeningTypeInstead)) {
                onTypeInstead()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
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
            HStack(spacing: 5) {
                Image(systemName: "lock")
                    .accessibilityHidden(true)
                Text(.voiceOnDevice)
            }
            .textStyle(.caption2(color: .secondaryLabel, lineLimit: 1))
            .frame(maxWidth: .infinity, alignment: .trailing)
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
