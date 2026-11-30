// Generated from the Saidspend Colour palette board. Keep in sync with docs/DESIGN_SYSTEM.md.

import SwiftUI

/// Every solid colour token in the design system, each with a light and a dark value.
///
/// There are 40 solid tokens here. With the two gradients in ``Gradients.swift`` that makes the 42 tokens
/// on the Colour palette board. Use them through the `Color` statics (`Color.secondaryLabel`) or with a
/// leading dot wherever a `ShapeStyle` is expected (`.foregroundStyle(.secondaryLabel)`).
public enum ColorToken: String, CaseIterable, Sendable {

    // MARK: Brand
    /// Solid Dusk accent: chart line and dots, category swatches, focus ring, app tint.
    case tintColor
    /// Text and icons on the accent gradient.
    case onAccent
    /// Glow around the listening mic.
    case accentHalo

    // MARK: Backgrounds
    /// Every screen.
    case systemBackground
    /// Cards, stat tiles, donut card.
    case secondarySystemBackground
    /// Avatars, chips, empty bars.
    case tertiarySystemBackground
    /// Inset grouped lists: Settings, forms, Categories.
    case secondarySystemGroupedBackground
    /// Sheets: Confirm, Listening, Didn't catch that.
    case elevatedBackground
    /// Home chart card (dark in both modes).
    case inverseBackground

    // MARK: Text
    /// Titles, amounts, body text.
    case label
    /// Dates, merchants, list values and footers, mono labels.
    case secondaryLabel
    /// Hints, placeholders, faint text.
    case tertiaryLabel
    /// Disclosure chevrons.
    case quaternaryLabel

    // MARK: Separators
    /// Row dividers in grouped lists.
    case separator
    /// Card borders, Home row dividers, dashed boxes.
    case opaqueSeparator

    // MARK: Fills and controls
    /// Save buttons, "Tap to say an expense" bar.
    case primaryButton
    /// Text on the primary button.
    case onPrimaryButton
    /// Date pill, segmented-control track.
    case tertiarySystemFill
    /// Selected segment.
    case segmentSelected
    /// Switch on track.
    case systemGreen
    /// Switch off track.
    case switchTrackOff
    /// Save button before the amount is filled in.
    case disabledFill
    /// Text on a disabled button.
    case disabledLabel

    // MARK: Status and materials
    /// Delete, errors, destructive actions.
    case systemRed
    /// Healthy states in Developer mode.
    case success
    /// Glass button fill (approximation; prefer .glassEffect on iOS 26).
    case glassFill
    /// Glass button edge highlight (approximation).
    case glassBorder
    /// Behind every bottom sheet.
    case scrim
    /// Sheet handle.
    case grabber

    // MARK: Charts
    /// Text on the chart card.
    case chartLabel
    /// Axis labels and totals on the chart card.
    case chartSecondaryLabel
    /// Chips and empty bars on the chart card.
    case chartChip
    /// Past days' bars.
    case chartBar
    /// Biggest category (accent).
    case chart1
    /// Second category.
    case chart2
    /// Third category.
    case chart3
    /// Fourth category.
    case chart4
    /// Fifth category.
    case chart5
    /// Sixth category and Other.
    case chart6
    /// Unspoken part of the listening waveform.
    case waveformInactive
}

extension ColorToken {
    /// The light and dark values for this token.
    var values: (light: RGBA, dark: RGBA) {
        switch self {
        case .tintColor: (RGBA(0xD6A0CC), RGBA(0xE09CC6))
        case .onAccent: (RGBA(0x141312), RGBA(0x141312))
        case .accentHalo: (RGBA(0xD6A0CC, alpha: 0.2), RGBA(0xE09CC6, alpha: 0.18))
        case .systemBackground: (RGBA(0xF3EFE7), RGBA(0x0F0E0D))
        case .secondarySystemBackground: (RGBA(0xFFFFFF), RGBA(0x1C1C1E))
        case .tertiarySystemBackground: (RGBA(0xE9E4DA), RGBA(0x2A2825))
        case .secondarySystemGroupedBackground: (RGBA(0xFFFFFF), RGBA(0x1C1C1E))
        case .elevatedBackground: (RGBA(0xF3EFE7), RGBA(0x151412))
        case .inverseBackground: (RGBA(0x141312), RGBA(0x1C1C1E))
        case .label: (RGBA(0x141312), RGBA(0xF3EFE7))
        case .secondaryLabel: (RGBA(0x5E5A53), RGBA(0xA39E94))
        case .tertiaryLabel: (RGBA(0xA39E94), RGBA(0x6E6A62))
        case .quaternaryLabel: (RGBA(0xC4C4C7), RGBA(0x5A5A5E))
        case .separator: (RGBA(0x3C3C43, alpha: 0.18), RGBA(0x545458, alpha: 0.5))
        case .opaqueSeparator: (RGBA(0xDAD4C8), RGBA(0x2E2C28))
        case .primaryButton: (RGBA(0x141312), RGBA(0xF3EFE7))
        case .onPrimaryButton: (RGBA(0xF3EFE7), RGBA(0x141312))
        case .tertiarySystemFill: (RGBA(0x767680, alpha: 0.12), RGBA(0x767680, alpha: 0.24))
        case .segmentSelected: (RGBA(0xFFFFFF), RGBA(0x636366))
        case .systemGreen: (RGBA(0x34C759), RGBA(0x30D158))
        case .switchTrackOff: (RGBA(0xE9E9EA), RGBA(0x39393D))
        case .disabledFill: (RGBA(0xD9D3C7), RGBA(0x2E2C28))
        case .disabledLabel: (RGBA(0x5E5A53), RGBA(0x8A857C))
        case .systemRed: (RGBA(0xD70015), RGBA(0xFF453A))
        case .success: (RGBA(0x248A3D), RGBA(0x30D158))
        case .glassFill: (RGBA(0xFFFFFF, alpha: 0.62), RGBA(0x3A3834, alpha: 0.55))
        case .glassBorder: (RGBA(0xFFFFFF, alpha: 0.85), RGBA(0xFFFFFF, alpha: 0.14))
        case .scrim: (RGBA(0x141312, alpha: 0.45), RGBA(0x000000, alpha: 0.62))
        case .grabber: (RGBA(0x3C3C43, alpha: 0.3), RGBA(0xEBEBF5, alpha: 0.3))
        case .chartLabel: (RGBA(0xF3EFE7), RGBA(0xF3EFE7))
        case .chartSecondaryLabel: (RGBA(0xA7A196), RGBA(0xA39E94))
        case .chartChip: (RGBA(0x2A2825), RGBA(0x2A2825))
        case .chartBar: (RGBA(0xE9E4DA), RGBA(0xCFC9BE))
        case .chart1: (RGBA(0xD6A0CC), RGBA(0xE09CC6))
        case .chart2: (RGBA(0xF3EFE7), RGBA(0xF3EFE7))
        case .chart3: (RGBA(0xC9C2B5), RGBA(0xC9C2B5))
        case .chart4: (RGBA(0x8F897F), RGBA(0x8F897F))
        case .chart5: (RGBA(0x615C55), RGBA(0x615C55))
        case .chart6: (RGBA(0x3D3A36), RGBA(0x3D3A36))
        case .waveformInactive: (RGBA(0xD3CDC1), RGBA(0x3A3733))
        }
    }

    /// A colour that switches between the light and dark value with the environment's colour scheme.
    public var color: Color {
        let (light, dark): (RGBA, RGBA) = values
        return Color(light: light, dark: dark)
    }
}

public extension Color {
    /// Solid Dusk accent: chart line and dots, category swatches, focus ring, app tint.
    static var tintColor: Color { ColorToken.tintColor.color }
    /// Text and icons on the accent gradient.
    static var onAccent: Color { ColorToken.onAccent.color }
    /// Glow around the listening mic.
    static var accentHalo: Color { ColorToken.accentHalo.color }
    /// Every screen.
    static var systemBackground: Color { ColorToken.systemBackground.color }
    /// Cards, stat tiles, donut card.
    static var secondarySystemBackground: Color { ColorToken.secondarySystemBackground.color }
    /// Avatars, chips, empty bars.
    static var tertiarySystemBackground: Color { ColorToken.tertiarySystemBackground.color }
    /// Inset grouped lists: Settings, forms, Categories.
    static var secondarySystemGroupedBackground: Color { ColorToken.secondarySystemGroupedBackground.color }
    /// Sheets: Confirm, Listening, Didn't catch that.
    static var elevatedBackground: Color { ColorToken.elevatedBackground.color }
    /// Home chart card (dark in both modes).
    static var inverseBackground: Color { ColorToken.inverseBackground.color }
    /// Titles, amounts, body text.
    static var label: Color { ColorToken.label.color }
    /// Dates, merchants, list values and footers, mono labels.
    static var secondaryLabel: Color { ColorToken.secondaryLabel.color }
    /// Hints, placeholders, faint text.
    static var tertiaryLabel: Color { ColorToken.tertiaryLabel.color }
    /// Disclosure chevrons.
    static var quaternaryLabel: Color { ColorToken.quaternaryLabel.color }
    /// Row dividers in grouped lists.
    static var separator: Color { ColorToken.separator.color }
    /// Card borders, Home row dividers, dashed boxes.
    static var opaqueSeparator: Color { ColorToken.opaqueSeparator.color }
    /// Save buttons, "Tap to say an expense" bar.
    static var primaryButton: Color { ColorToken.primaryButton.color }
    /// Text on the primary button.
    static var onPrimaryButton: Color { ColorToken.onPrimaryButton.color }
    /// Date pill, segmented-control track.
    static var tertiarySystemFill: Color { ColorToken.tertiarySystemFill.color }
    /// Selected segment.
    static var segmentSelected: Color { ColorToken.segmentSelected.color }
    /// Switch on track.
    static var systemGreen: Color { ColorToken.systemGreen.color }
    /// Switch off track.
    static var switchTrackOff: Color { ColorToken.switchTrackOff.color }
    /// Save button before the amount is filled in.
    static var disabledFill: Color { ColorToken.disabledFill.color }
    /// Text on a disabled button.
    static var disabledLabel: Color { ColorToken.disabledLabel.color }
    /// Delete, errors, destructive actions.
    static var systemRed: Color { ColorToken.systemRed.color }
    /// Healthy states in Developer mode.
    static var success: Color { ColorToken.success.color }
    /// Glass button fill (approximation; prefer .glassEffect on iOS 26).
    static var glassFill: Color { ColorToken.glassFill.color }
    /// Glass button edge highlight (approximation).
    static var glassBorder: Color { ColorToken.glassBorder.color }
    /// Behind every bottom sheet.
    static var scrim: Color { ColorToken.scrim.color }
    /// Sheet handle.
    static var grabber: Color { ColorToken.grabber.color }
    /// Text on the chart card.
    static var chartLabel: Color { ColorToken.chartLabel.color }
    /// Axis labels and totals on the chart card.
    static var chartSecondaryLabel: Color { ColorToken.chartSecondaryLabel.color }
    /// Chips and empty bars on the chart card.
    static var chartChip: Color { ColorToken.chartChip.color }
    /// Past days' bars.
    static var chartBar: Color { ColorToken.chartBar.color }
    /// Biggest category (accent).
    static var chart1: Color { ColorToken.chart1.color }
    /// Second category.
    static var chart2: Color { ColorToken.chart2.color }
    /// Third category.
    static var chart3: Color { ColorToken.chart3.color }
    /// Fourth category.
    static var chart4: Color { ColorToken.chart4.color }
    /// Fifth category.
    static var chart5: Color { ColorToken.chart5.color }
    /// Sixth category and Other.
    static var chart6: Color { ColorToken.chart6.color }
    /// Unspoken part of the listening waveform.
    static var waveformInactive: Color { ColorToken.waveformInactive.color }
}

// Leading-dot access in `foregroundStyle`, `background`, `fill` and so on.
// `separator` is left out because SwiftUI already has a `.separator` shape style; write `Color.separator`.
public extension ShapeStyle where Self == Color {
    static var tintColor: Color { ColorToken.tintColor.color }
    static var onAccent: Color { ColorToken.onAccent.color }
    static var accentHalo: Color { ColorToken.accentHalo.color }
    static var systemBackground: Color { ColorToken.systemBackground.color }
    static var secondarySystemBackground: Color { ColorToken.secondarySystemBackground.color }
    static var tertiarySystemBackground: Color { ColorToken.tertiarySystemBackground.color }
    static var secondarySystemGroupedBackground: Color { ColorToken.secondarySystemGroupedBackground.color }
    static var elevatedBackground: Color { ColorToken.elevatedBackground.color }
    static var inverseBackground: Color { ColorToken.inverseBackground.color }
    static var label: Color { ColorToken.label.color }
    static var secondaryLabel: Color { ColorToken.secondaryLabel.color }
    static var tertiaryLabel: Color { ColorToken.tertiaryLabel.color }
    static var quaternaryLabel: Color { ColorToken.quaternaryLabel.color }
    static var opaqueSeparator: Color { ColorToken.opaqueSeparator.color }
    static var primaryButton: Color { ColorToken.primaryButton.color }
    static var onPrimaryButton: Color { ColorToken.onPrimaryButton.color }
    static var tertiarySystemFill: Color { ColorToken.tertiarySystemFill.color }
    static var segmentSelected: Color { ColorToken.segmentSelected.color }
    static var systemGreen: Color { ColorToken.systemGreen.color }
    static var switchTrackOff: Color { ColorToken.switchTrackOff.color }
    static var disabledFill: Color { ColorToken.disabledFill.color }
    static var disabledLabel: Color { ColorToken.disabledLabel.color }
    static var systemRed: Color { ColorToken.systemRed.color }
    static var success: Color { ColorToken.success.color }
    static var glassFill: Color { ColorToken.glassFill.color }
    static var glassBorder: Color { ColorToken.glassBorder.color }
    static var scrim: Color { ColorToken.scrim.color }
    static var grabber: Color { ColorToken.grabber.color }
    static var chartLabel: Color { ColorToken.chartLabel.color }
    static var chartSecondaryLabel: Color { ColorToken.chartSecondaryLabel.color }
    static var chartChip: Color { ColorToken.chartChip.color }
    static var chartBar: Color { ColorToken.chartBar.color }
    static var chart1: Color { ColorToken.chart1.color }
    static var chart2: Color { ColorToken.chart2.color }
    static var chart3: Color { ColorToken.chart3.color }
    static var chart4: Color { ColorToken.chart4.color }
    static var chart5: Color { ColorToken.chart5.color }
    static var chart6: Color { ColorToken.chart6.color }
    static var waveformInactive: Color { ColorToken.waveformInactive.color }
}
