import CoreNavigation
import CoreVoice
import MobileDesignSystem
import SaidspendPreviews
import SwiftUI

// The Home tab's navigation stack and add-expense sheet, driven by its own Router.
struct HomeTabView: View {
    @Bindable var router: Router

    var body: some View {
        NavigationStack(path: $router.path) {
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
        .environment(router)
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
        HomeTabView(router: Router())
    }
}
#endif
