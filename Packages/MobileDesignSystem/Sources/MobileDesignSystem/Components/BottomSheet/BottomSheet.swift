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

// Adds the sheet's inset, drag indicator and background, and picks its detent. For
// `.content` it measures the content's natural height and uses that as the
// only detent, falling back to `.medium` until the first measurement arrives.
private struct BottomSheetContainer<Content: View>: View {
    let height: BottomSheetHeight
    @ViewBuilder let content: () -> Content

    @State private var contentHeight: CGFloat = 0

    var body: some View {
        sized
            .presentationDragIndicator(.visible)
            .presentationBackground(Color.elevatedBackground)
    }

    @ViewBuilder
    private var sized: some View {
        switch height {
        case .full:
            padded
                .frame(maxHeight: .infinity, alignment: .top)
                .presentationDetents([.large])
        case .content:
            padded
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { newHeight in
                    contentHeight = newHeight
                }
                .frame(maxHeight: .infinity, alignment: .top)
                .presentationDetents(contentHeight > 0 ? [.height(contentHeight)] : [.medium])
        }
    }

    private var padded: some View {
        content()
            .padding(.horizontal, 16)
            .padding(.top, 24)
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
