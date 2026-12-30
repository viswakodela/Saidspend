import SaidspendRepository
import SwiftUI

// Reads the store and hands it to the content view, which needs it to create its view model.
struct SettingsView: View {
    @Environment(Repositories.self) private var repositories

    var body: some View {
        SettingsContentView(repositories: repositories)
    }
}
