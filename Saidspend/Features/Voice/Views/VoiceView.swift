import CoreNavigation
import MobileDesignSystem
import SaidspendPreviews
import SaidspendRepository
import SwiftUI

struct VoiceView: View {
    var step: ListeningStep = .listening

    @Environment(Repositories.self) private var repositories

    var body: some View {
        VoiceContentView(
            repositories: repositories,
            step: step
        )
    }
}

#if DEBUG
#Preview("Light") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                VoiceView()
            }
            .environment(Router())
    }
}

#Preview("Dark") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                VoiceView()
            }
            .environment(Router())
    }
    .preferredColorScheme(.dark)
}
#endif
