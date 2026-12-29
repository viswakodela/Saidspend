import SwiftUI

/// How tall a bottom sheet opens.
public enum BottomSheetHeight: Sendable {
    /// The full height of the screen (the system `.large` detent).
    case full
    /// Only as tall as the content passed in.
    case content
}

public extension View {
    /// Presents `content` in a bottom sheet. It opens full height unless you pass `height: .content`.
    ///
    /// ```swift
    /// .bottomSheet(isPresented: $isAdding, height: .content) {
    ///     ManualEntryView()
    /// }
    /// ```
    func bottomSheet<Content: View>(
        isPresented: Binding<Bool>,
        height: BottomSheetHeight = .full,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        sheet(isPresented: isPresented, onDismiss: onDismiss) {
            BottomSheetContainer(height: height, content: content)
        }
    }

    /// Presents a bottom sheet for `item` while it isn't nil. It opens full height unless you pass `height: .content`.
    func bottomSheet<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        height: BottomSheetHeight = .full,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        bottomSheet(
            item: item,
            height: { _ in height },
            onDismiss: onDismiss,
            content: content
        )
    }

    /// Presents a bottom sheet for `item` while it isn't nil, with a height picked for each item,
    /// for one presenter that opens different sheets.
    ///
    /// ```swift
    /// .bottomSheet(item: $sheet, height: { sheet in sheet == .voice ? .content : .full }) { sheet in
    ///     …
    /// }
    /// ```
    func bottomSheet<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        height: @escaping (Item) -> BottomSheetHeight,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        sheet(item: item, onDismiss: onDismiss) { item in
            BottomSheetContainer(height: height(item)) {
                content(item)
            }
        }
    }
}

public extension View {
    /// Makes the bottom sheet around this view full height while `isActive` is true, even one
    /// opened with `height: .content`. For content that can grow taller than the screen, so it
    /// has to scroll.
    func fillsBottomSheet(_ isActive: Bool = true) -> some View {
        preference(key: FillsBottomSheetKey.self, value: isActive)
    }
}

private struct FillsBottomSheetKey: PreferenceKey {
    static let defaultValue: Bool = false

    static func reduce(
        value: inout Bool,
        nextValue: () -> Bool
    ) {
        value = value || nextValue()
    }
}

// Adds the sheet's inset, drag indicator and background, and picks its detent. For
// `.content` it measures the content's natural height and uses that as the
// only detent, falling back to `.medium` until the first measurement arrives.
// When there's less room than that, such as with the keyboard open, the content
// gets the room there is, so a `ScrollView` in it scrolls.
private struct BottomSheetContainer<Content: View>: View {
    let height: BottomSheetHeight
    @ViewBuilder let content: () -> Content

    @State private var contentHeight: CGFloat = 0
    @State private var isFilled: Bool = false

    // One chain of modifiers for both heights, not a `switch`: switching branches would
    // rebuild the content and lose its state when `fillsBottomSheet` changes.
    var body: some View {
        NaturalHeightLayout(fitsContent: fitsContent) {
            padded
            naturalHeightReader
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .presentationDetents(detents)
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.elevatedBackground)
        .onPreferenceChange(FillsBottomSheetKey.self) { [$isFilled] newValue in
            $isFilled.wrappedValue = newValue
        }
    }

    private var fitsContent: Bool {
        height == .content && !isFilled
    }

    private var detents: Set<PresentationDetent> {
        guard fitsContent else {
            return [.large]
        }
        return contentHeight > 0 ? [.height(contentHeight)] : [.medium]
    }

    private var naturalHeightReader: some View {
        Color.clear
            .accessibilityHidden(true)
            .allowsHitTesting(false)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.height
            } action: { newHeight in
                if fitsContent {
                    contentHeight = newHeight
                }
            }
    }

    private var padded: some View {
        content()
            .padding(.horizontal, 16)
            .padding(.top, 24)
    }
}

// Places the content at its natural height, or shorter when there's less room. The second view
// always gets the natural height, so the sheet can read it even while the content is shorter.
private struct NaturalHeightLayout: Layout {
    let fitsContent: Bool

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        guard let content = subviews.first else {
            return .zero
        }
        guard fitsContent else {
            return content.sizeThatFits(proposal)
        }
        let naturalSize: CGSize = naturalSize(of: content, width: proposal.width)
        return CGSize(
            width: naturalSize.width,
            height: min(naturalSize.height, proposal.height ?? .infinity)
        )
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        guard let content = subviews.first, let heightReader = subviews.last else {
            return
        }
        content.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
        heightReader.place(
            at: bounds.origin,
            proposal: ProposedViewSize(
                width: 0,
                height: naturalSize(of: content, width: bounds.width).height
            )
        )
    }

    private func naturalSize(
        of content: LayoutSubview,
        width: CGFloat?
    ) -> CGSize {
        content.sizeThatFits(ProposedViewSize(width: width, height: nil))
    }
}

#Preview("Light") {
    Color.systemBackground
        .bottomSheet(isPresented: .constant(true)) {
            Text(verbatim: "Sheet content")
                .textStyle(.body())
                .padding(.bottom, 24)
        }
}

#Preview("Dark") {
    Color.systemBackground
        .bottomSheet(isPresented: .constant(true)) {
            Text(verbatim: "Sheet content")
                .textStyle(.body())
                .padding(.bottom, 24)
        }
        .preferredColorScheme(.dark)
}

#Preview("Fits content") {
    Color.systemBackground
        .bottomSheet(isPresented: .constant(true), height: .content) {
            Text(verbatim: "Sheet content")
                .textStyle(.body())
                .padding(.bottom, 24)
        }
}
