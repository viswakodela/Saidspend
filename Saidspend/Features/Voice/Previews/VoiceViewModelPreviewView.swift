#if DEBUG
import MobileDesignSystem
import SwiftUI

// Builds a VoiceViewModel on the preview store and shows `content` in a
// bottom sheet that fits it, as Home opens the voice sheet. Use inside
// PreviewStoreView.
//
// The view model is built in the sheet content's init, not in `.task`:
// a sheet that opens before its content is ready measures a placeholder,
// sizes itself to that and doesn't pick up the content that comes later.
struct VoiceViewModelPreviewView<Content: View>: View {
    var step: VoiceStep = .listening
    var transcript: VoiceTranscript = VoiceTranscript(
        settledText: "Spent forty-two fifty on dinner at Sakura Sushi",
        inProgressText: "on Tuesday"
    )
    var audioLevels: [Double] = VoiceWaveformView.previewLevels
    var heardExpenses: [HeardExpense] = []
    @ViewBuilder var content: (VoiceViewModel) -> Content

    @Environment(Repositories.self) private var repositories

    var body: some View {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                SheetContent(
                    viewModel: VoiceViewModel(
                        repositories: repositories,
                        step: step,
                        transcript: transcript,
                        audioLevels: audioLevels,
                        heardExpenses: heardExpenses
                    ),
                    content: content
                )
            }
    }
}

private struct SheetContent<Content: View>: View {
    @State private var viewModel: VoiceViewModel
    private let content: (VoiceViewModel) -> Content

    init(
        viewModel: VoiceViewModel,
        content: @escaping (VoiceViewModel) -> Content
    ) {
        _viewModel = State(initialValue: viewModel)
        self.content = content
    }

    var body: some View {
        content(viewModel)
    }
}
#endif
