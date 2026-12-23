import MobileDesignSystem
import SwiftUI

struct VoiceView: View {
    var step: ListeningStep = .listening
    let onTypeInstead: () -> Void

    @Environment(Repositories.self) private var repositories

    var body: some View {
        VoiceContentView(
            repositories: repositories,
            step: step,
            onTypeInstead: onTypeInstead
        )
    }
}

#if DEBUG
#Preview("Light") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                VoiceView(onTypeInstead: {})
            }
    }
}

#Preview("Dark") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                VoiceView(onTypeInstead: {})
            }
    }
    .preferredColorScheme(.dark)
}
#endif
