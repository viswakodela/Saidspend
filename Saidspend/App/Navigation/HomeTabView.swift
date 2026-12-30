import CoreNavigation
import CoreVoice
import MobileDesignSystem
import SaidspendPreviews
import SwiftUI

// The Home tab's navigation stack and add-expense sheet, driven by the window's Router.
struct HomeTabView: View {
    @Environment(Router.self) private var router

    var body: some View {
        @Bindable var router: Router = router
        NavigationStack(path: $router.homePath) {
            HomeView()
                .navigationDestination(for: HomeRoute.self) { route in
                    route.destination
                }
        }
        .bottomSheet(
            item: $router.addExpenseSheet,
            height: sheetHeight
        ) { sheet in
            switch sheet {
            case .manualEntry:
                ManualEntryView()
            case .voice:
                VoiceView()
            case .voiceNotReady:
                VoiceView(step: .error(.notReady))
            }
        }
    }

    // Voice starts small while listening and grows to fit each step.
    private func sheetHeight(for sheet: AddExpenseSheet) -> BottomSheetHeight {
        switch sheet {
        case .manualEntry:
            .full
        case .voice, .voiceNotReady:
            .content
        }
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        RootTabView()
    }
}
#endif
