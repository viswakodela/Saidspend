#if DEBUG
import MobileDesignSystem
import SwiftUI

// Builds a VoiceViewModel on the preview store and shows `content` in a
// bottom sheet that fits it, as Home opens the voice sheet. Use inside
// PreviewStoreView.
struct VoiceViewModelPreviewView<Content: View>: View {
    var step: VoiceStep = .listening
    var transcript: VoiceTranscript = VoiceTranscript(
        settledText: "Spent forty-two fifty on dinner at Sakura Sushi",
        inProgressText: "on Tuesday"
    )
    var audioLevels: [Double] = VoiceWaveformView.previewLevels
    @ViewBuilder var content: (VoiceViewModel) -> Content

    @Environment(Repositories.self) private var repositories
    @State private var viewModel: VoiceViewModel?

    var body: some View {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                if let viewModel {
                    content(viewModel)
                } else {
                    ProgressView()
                }
            }
            .task {
                viewModel = VoiceViewModel(
                    repositories: repositories,
                    step: step,
                    transcript: transcript,
                    audioLevels: audioLevels
                )
            }
    }
}
#endif
