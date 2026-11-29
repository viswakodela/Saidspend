import SwiftUI

/// The font family a text style draws with, like Apple's `Font.Design`.
public enum TextDesign: String, CaseIterable, Sendable {
    /// Archivo Expanded. Titles and amounts.
    case brand
    /// SF Pro. Everything people read in lists and forms.
    case system
    /// JetBrains Mono, always uppercase. Small labels.
    case mono
}

extension EnvironmentValues {
    /// A design that overrides each text style's default design, set with `.textDesign(_:)`.
    @Entry var textDesign: TextDesign? = nil
}

public extension View {
    /// Swaps the font family for every `.textStyle(_:)` inside this view, like `.fontDesign(_:)`.
    ///
    /// ```swift
    /// Text("Today").textStyle(.subheadline()).textDesign(.brand)
    /// VStack { … }.textDesign(.mono)
    /// ```
    ///
    /// Pass `nil` to go back to each style's own design.
    func textDesign(_ design: TextDesign?) -> some View {
        environment(\.textDesign, design)
    }
}
