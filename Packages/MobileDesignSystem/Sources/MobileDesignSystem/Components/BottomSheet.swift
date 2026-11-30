import SwiftUI

public extension View {
    /// Presents `content` in a bottom sheet that is only as tall as the content.
    ///
    /// ```swift
    /// .bottomSheet(isPresented: $isAdding) {
    ///     ManualEntryView()
    /// }
    /// ```
    func bottomSheet<Content: View>(
        isPresented: Binding<Bool>,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        sheet(isPresented: isPresented, onDismiss: onDismiss) {
            BottomSheetContainer(content: content)
        }
    }

    /// Presents a bottom sheet for `item` while it isn't nil, sized to its content.
    func bottomSheet<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        sheet(item: item, onDismiss: onDismiss) { item in
            BottomSheetContainer {
                content(item)
            }
        }
    }
}

// Measures the content's natural height and uses it as the sheet's only
// detent, so the sheet stops at the content instead of opening full height.
// Until the first measurement arrives it uses `.medium`.
private struct BottomSheetContainer<Content: View>: View {
    @ViewBuilder let content: () -> Content

    @State private var height: CGFloat = 0

    var body: some View {
        content()
            .padding(.horizontal, 16)
            .padding(.top, 24)
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.height
            } action: { newHeight in
                height = newHeight
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .presentationDetents(height > 0 ? [.height(height)] : [.medium])
            .presentationDragIndicator(.visible)
//            .presentationBackground(Color.elevatedBackground)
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
