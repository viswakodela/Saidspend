import SaidspendShared
import SwiftUI

extension View {
    /// Asks whether to change or delete only this expense, or this and all later ones.
    /// `role` is `.destructive` when both choices delete.
    public func repeatingExpenseAlert(
        _ title: String,
        message: String,
        role: ButtonRole? = nil,
        isPresented: Binding<Bool>,
        onlyThisOne: @escaping () -> Void,
        thisAndLater: @escaping () -> Void
    ) -> some View {
        alert(title, isPresented: isPresented) {
            Button(
                String(localized: .repeatingOnlyThisOne),
                role: role,
                action: onlyThisOne
            )
            Button(
                String(localized: .repeatingThisAndLater),
                role: role,
                action: thisAndLater
            )
            // Empty because tapping any alert button closes the alert.
            Button(String(localized: CommonStrings.repeatingCancel), role: .cancel) {}
        } message: {
            Text(verbatim: message)
        }
    }
}
