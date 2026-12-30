import MobileDesignSystem
import SaidspendShared
import SwiftUI

/// A calendar with a Done button. Done always sets the date, even when the day shown first
/// is the one wanted, which a date picker alone can't tell apart from no choice.
struct DateChooserView: View {
    @State private var date: Date

    private let onDone: (Date) -> Void

    init(
        date: Date,
        onDone: @escaping (Date) -> Void
    ) {
        _date = State(initialValue: date)
        self.onDone = onDone
    }

    var body: some View {
        VStack(spacing: 16) {
            DatePicker(
                String(localized: CommonStrings.manualEntryDate),
                selection: $date,
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .tint(.tintColor)
            PrimaryButton(String(localized: .voiceConfirmChooseDateDone)) {
                onDone(date)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }
}

#Preview("Light") {
    DateChooserView(date: .now) { _ in }
}

#Preview("Dark") {
    DateChooserView(date: .now) { _ in }
        .preferredColorScheme(.dark)
}
