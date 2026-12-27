import SwiftUI

public extension View {
    /// Shows a `GlassMessage` at the bottom while `item` has a value, and sets it back to nil after
    /// 5 seconds. A new item restarts the 5 seconds. With VoiceOver on it stays until the button or
    /// the escape gesture is used, because 5 seconds is too short to reach it. `offset` moves it down,
    /// for a screen whose bottom buttons move too.
    func glassMessage<Item: Identifiable & Sendable>(
        item: Binding<Item?>,
        message: String,
        actionTitle: String,
        offset: CGFloat = 0,
        action: @escaping (Item) -> Void
    ) -> some View {
        modifier(
            GlassMessageModifier(
                item: item,
                message: message,
                actionTitle: actionTitle,
                offset: offset,
                action: action
            )
        )
    }
}

private struct GlassMessageModifier<Item: Identifiable & Sendable>: ViewModifier {
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Binding var item: Item?
    let message: String
    let actionTitle: String
    let offset: CGFloat
    let action: (Item) -> Void

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                ZStack {
                    if let item {
                        bar(for: item)
                    }
                }
                .animation(.default, value: item?.id)
                .offset(y: offset)
            }
    }

    // MARK: - Pieces

    private func bar(for shownItem: Item) -> some View {
        GlassMessage(message, actionTitle: actionTitle) {
            action(shownItem)
        }
        .frame(maxWidth: 480)
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
        .accessibilityElement(children: .contain)
        .accessibilityAction(.escape) {
            hide(shownItem)
        }
        .task {
            announce()
        }
        .task(id: isVoiceOverOn) {
            await hideAfterDelay(shownItem)
        }
        .id(shownItem.id)
        .transition(transition)
    }

    private var transition: AnyTransition {
        guard !reduceMotion else {
            return .opacity
        }
        return .move(edge: .bottom).combined(with: .opacity)
    }

    // MARK: - Hiding

    private func hideAfterDelay(_ shownItem: Item) async {
        guard !isVoiceOverOn else {
            return
        }
        do {
            try await Task.sleep(for: .seconds(5))
            hide(shownItem)
        } catch {
            // Cancelled: the message is already gone, or VoiceOver was just turned on.
        }
    }

    // A message on its way out must not hide the one that replaced it.
    private func hide(_ shownItem: Item) {
        guard item?.id == shownItem.id else {
            return
        }
        item = nil
    }

    // MARK: - VoiceOver

    private func announce() {
        var announcement: AttributedString = AttributedString(message)
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }
}
