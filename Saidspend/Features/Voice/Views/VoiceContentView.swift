import MobileDesignSystem
import SwiftUI

struct VoiceContentView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var viewModel: VoiceViewModel

    private let onTypeInstead: () -> Void

    init(
        repositories: Repositories,
        step: ListeningStep = .listening,
        onTypeInstead: @escaping () -> Void
    ) {
        self.onTypeInstead = onTypeInstead
        _viewModel = State(
            initialValue: VoiceViewModel(
                repositories: repositories,
                step: step
            )
        )
    }

    var body: some View {
        // A ZStack, not a Group: a Group passes its modifiers on to each step, so `blocksDismiss`
        // would be rebuilt on every step change and lose the sheet's own dismiss handling.
        ZStack(alignment: .top) {
            switch viewModel.step {
            case .listening:
                ListeningStepView(
                    viewModel: viewModel,
                    onTypeInstead: onTypeInstead
                )
            case .understanding:
                UnderstandingStepView(viewModel: viewModel)
            case .confirm:
                HeardExpenseConfirmView(viewModel: viewModel)
            case .notUnderstood:
                NotUnderstoodStepView(
                    viewModel: viewModel,
                    onTypeInstead: onTypeInstead
                )
            case .error(let error):
                ErrorStepView(
                    error: error,
                    onTypeInstead: onTypeInstead
                )
            }
        }
        .animation(.default, value: viewModel.step)
        .task(id: viewModel.stepToRun) {
            await viewModel.onStepAppear()
        }
        // Only the background counts as leaving: `.inactive` also comes with the microphone
        // prompt and Control Center.
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background:
                viewModel.onUserDidLeaveApp()
            case .active:
                viewModel.onUserDidReturnToApp()
            default:
                break
            }
        }
        .blocksDismiss(viewModel.hasChanges) {
            viewModel.onUserDidAttemptDismiss()
        }
        .alert(
            String(localized: .manualEntryDiscardTitle),
            isPresented: $viewModel.isConfirmingDiscard
        ) {
            // Empty because tapping any alert button closes the alert.
            Button(String(localized: .manualEntryKeepEditing), role: .cancel) {}
            Button(String(localized: .manualEntryDiscard), role: .destructive) {
                dismiss()
            }
        } message: {
            Text(.manualEntryDiscardMessage)
        }
    }
}

#if DEBUG
private struct VoiceStepPreviewView: View {
    let step: ListeningStep

    @Environment(Repositories.self) private var repositories

    var body: some View {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                VoiceContentView(
                    repositories: repositories,
                    step: step,
                    onTypeInstead: {}
                )
            }
    }
}

#Preview("Didn't catch that") {
    PreviewStoreView {
        VoiceStepPreviewView(step: .notUnderstood)
    }
}

#Preview("Error") {
    PreviewStoreView {
        VoiceStepPreviewView(step: .error(.microphoneOff))
    }
}
#endif
