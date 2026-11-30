import SwiftUI
import UIKit

public extension View {
    /// Applies one of the twelve Saidspend text styles: font, size, line height, tracking and case,
    /// scaled for the current Dynamic Type size. Colour and line limit are applied only when passed.
    ///
    /// ```swift
    /// Text("November").textStyle(.largeTitle())
    /// Text("Filled on-device").textStyle(.caption1(color: .secondaryLabel))
    /// ```
    func textStyle(_ style: AppTextStyle) -> some View {
        modifier(TextStyleModifier(style: style))
    }
}

struct TextStyleModifier: ViewModifier {
    let style: AppTextStyle

    @Environment(\.textDesign) private var designOverride
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        let resolved: ResolvedTextStyle = ResolvedTextStyle(
            spec: style.spec,
            design: designOverride ?? style.spec.design,
            dynamicTypeSize: dynamicTypeSize
        )
        content
            .font(resolved.font)
            .tracking(resolved.tracking)
            .lineSpacing(resolved.lineSpacing)
            .textCase(resolved.uppercase ? .uppercase : nil)
            .lineLimit(style.lineLimit)
            .modifier(OptionalForegroundStyle(color: style.color))
    }
}

private struct OptionalForegroundStyle: ViewModifier {
    let color: Color?

    func body(content: Content) -> some View {
        if let color {
            content.foregroundStyle(color)
        } else {
            content
        }
    }
}

/// A text style turned into concrete font values for one Dynamic Type size.
@MainActor
struct ResolvedTextStyle {
    let font: Font
    let pointSize: CGFloat
    let tracking: CGFloat
    let lineSpacing: CGFloat
    let uppercase: Bool
    /// The design actually drawn. Brand falls back to system at accessibility sizes.
    let drawnDesign: TextDesign

    init(spec: TextStyleSpec, design: TextDesign, dynamicTypeSize: DynamicTypeSize) {
        let traits: UITraitCollection = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
        let metrics: UIFontMetrics = UIFontMetrics(forTextStyle: spec.scalesWith.uiTextStyle)
        var size: CGFloat = metrics.scaledValue(for: spec.size, compatibleWith: traits)
        let scale: CGFloat = size / spec.size

        // Wide uppercase headings overflow fast at accessibility sizes, so they switch to
        // normal-width SF Pro and grow more slowly.
        var drawn: TextDesign = design
        if design == .brand && dynamicTypeSize.isAccessibilitySize {
            drawn = .system
            size = min(size, spec.size * 1.35)
        }

        let uiFont: UIFont
        switch drawn {
        case .brand:
            uiFont = UIFont(name: spec.brandFont.rawValue, size: size)
                ?? Self.loadAfterRegistering(spec.brandFont.rawValue, size: size)
                ?? UIFont.systemFont(ofSize: size, weight: .heavy)
        case .mono:
            uiFont = UIFont(name: MonoFont.semiBold, size: size)
                ?? Self.loadAfterRegistering(MonoFont.semiBold, size: size)
                ?? UIFont.monospacedSystemFont(ofSize: size, weight: .semibold)
        case .system:
            let weight: SystemWeight = design == .brand ? SystemWeight.bold : spec.systemWeight
            uiFont = UIFont.systemFont(ofSize: size, weight: weight.uiFont)
        }

        font = Font(uiFont as CTFont)
        pointSize = size
        tracking = spec.tracking * min(scale, 1.5)
        lineSpacing = max(0, spec.lineHeight * (size / spec.size) - uiFont.lineHeight)
        uppercase = spec.uppercase || drawn == .mono || design == .mono
        drawnDesign = drawn
    }

    private static func loadAfterRegistering(_ name: String, size: CGFloat) -> UIFont? {
        FontRegistrar.registerIfNeeded()
        return UIFont(name: name, size: size)
    }
}
