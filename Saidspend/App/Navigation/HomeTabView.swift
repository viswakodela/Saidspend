import CoreNavigation
import CoreVoice
import MobileDesignSystem
import SaidspendPreviews
import SaidspendShared
import SwiftUI

// The Home tab's navigation stack and add-expense sheet, driven by the window's Router.
struct HomeTabView: View {
    @Environment(Router.self) private var router
    @Environment(ExpenseDeletionState.self) private var deletion

    var body: some View {
        @Bindable var router: Router = router
        NavigationStack(path: homePath) {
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

    // Leaves a closed list's Undo message behind, so it isn't on the list below too. Done in the
    // same step as going back: a moment later, that list would already be showing it.
    private var homePath: Binding<[HomeRoute]> {
        Binding(
            get: {
                router.homePath
            },
            set: { newPath in
                if router.leavesExpenseList(goingTo: newPath) {
                    deletion.deletedExpense = nil
                }
                router.homePath = newPath
            }
        )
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
