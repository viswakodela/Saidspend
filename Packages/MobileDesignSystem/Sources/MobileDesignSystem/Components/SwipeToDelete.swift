import SwiftUI

// SwiftUI's swipe actions work outside a List only on iOS 27 and later. These two modifiers
// keep that check in one place, so a screen never needs its own.
public extension View {
    /// Lets a row in a `ScrollView` be deleted: swipe it left on iOS 27 and later, or press and
    /// hold it on older versions. The `ScrollView` needs `.swipeToDeleteContainer()`.
    func swipeToDelete(
        _ title: String,
        action: @escaping () -> Void
    ) -> some View {
        modifier(SwipeToDeleteModifier(title: title, action: action))
    }

    /// Goes on the `ScrollView` around rows with `.swipeToDelete`. Keeps only one row open at a
    /// time and closes it when the user scrolls.
    func swipeToDeleteContainer() -> some View {
        modifier(SwipeToDeleteContainerModifier())
    }
}

private struct SwipeToDeleteModifier: ViewModifier {
    let title: String
    let action: () -> Void

    func body(content: Content) -> some View {
        if #available(iOS 27, *) {
            content.swipeActions(edge: .trailing) {
                // Not the destructive role: that removes the row before it's really deleted.
                Button(
                    title,
                    systemImage: "trash",
                    action: action
                )
                .tint(Color.systemRed)
            }
        } else {
            content.contextMenu {
                Button(
                    title,
                    systemImage: "trash",
                    role: .destructive,
                    action: action
                )
            }
        }
    }
}

private struct SwipeToDeleteContainerModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 27, *) {
            content.swipeActionsContainer()
        } else {
            content
        }
    }
}

#Preview {
    ScrollView {
        LazyVStack {
            Text(verbatim: "Swipe left, or press and hold before iOS 27")
                .textStyle(.body())
                .padding()
                .swipeToDelete("Delete") {}
        }
    }
    .swipeToDeleteContainer()
}
