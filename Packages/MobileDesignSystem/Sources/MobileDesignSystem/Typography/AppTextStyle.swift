import SwiftUI
import UIKit

/// The twelve Saidspend text styles, named after Apple's and set at Apple's default sizes.
///
/// Each style scales with Dynamic Type from the system style of the same name. Apply one with
/// `.textStyle(_:)`, optionally passing a colour or a line limit:
///
/// ```swift
/// Text("November").textStyle(.largeTitle())
/// Text("Sakura Sushi").textStyle(.body(color: .secondaryLabel, lineLimit: 1))
/// ```
public enum AppTextStyle: Sendable {
    /// 52 pt Archivo Expanded ExtraBold. Big amounts on Confirm, Edit and Manual entry.
    case extraLargeTitle(color: Color? = nil, lineLimit: Int? = nil)
    /// 34 pt Archivo Expanded ExtraBold, uppercase. Screen titles like NOVEMBER.
    case largeTitle(color: Color? = nil, lineLimit: Int? = nil)
    /// 28 pt Archivo Expanded ExtraBold. Onboarding headings.
    case title1(color: Color? = nil, lineLimit: Int? = nil)
    /// 22 pt Archivo Expanded ExtraBold, uppercase. Expense name on Edit, donut total.
    case title2(color: Color? = nil, lineLimit: Int? = nil)
    /// 20 pt Archivo Expanded Bold. "You said" quote, "Try saying" hint.
    case title3(color: Color? = nil, lineLimit: Int? = nil)
    /// 17 pt SF Pro Semibold. Nav titles, buttons, sheet headings.
    case headline(color: Color? = nil, lineLimit: Int? = nil)
    /// 17 pt SF Pro Regular. List rows, form fields, settings.
    case body(color: Color? = nil, lineLimit: Int? = nil)
    /// 16 pt SF Pro Regular. Empty-state and explainer text.
    case callout(color: Color? = nil, lineLimit: Int? = nil)
    /// 15 pt SF Pro Semibold. Expense row names.
    case subheadline(color: Color? = nil, lineLimit: Int? = nil)
    /// 13 pt SF Pro Regular. Helper text under lists, section headers.
    case footnote(color: Color? = nil, lineLimit: Int? = nil)
    /// 12 pt SF Pro Regular. Secondary details, timestamps.
    case caption1(color: Color? = nil, lineLimit: Int? = nil)
    /// 11 pt JetBrains Mono SemiBold, uppercase. Small labels, chart axes, tags.
    case caption2(color: Color? = nil, lineLimit: Int? = nil)

    /// Every style with no colour or line limit, in size order. Handy for previews and tests.
    public static let allStyles: [AppTextStyle] = [
        .extraLargeTitle(), .largeTitle(), .title1(), .title2(), .title3(), .headline(),
        .body(), .callout(), .subheadline(), .footnote(), .caption1(), .caption2(),
    ]

    /// The style's Apple name, such as `"largeTitle"`.
    public var name: String { spec.name }

    /// The colour passed to the style, if any.
    public var color: Color? { parts.color }

    /// The line limit passed to the style, if any.
    public var lineLimit: Int? { parts.lineLimit }

    private var parts: (spec: TextStyleSpec, color: Color?, lineLimit: Int?) {
        switch self {
        case let .extraLargeTitle(color, lineLimit): (.extraLargeTitle, color, lineLimit)
        case let .largeTitle(color, lineLimit): (.largeTitle, color, lineLimit)
        case let .title1(color, lineLimit): (.title1, color, lineLimit)
        case let .title2(color, lineLimit): (.title2, color, lineLimit)
        case let .title3(color, lineLimit): (.title3, color, lineLimit)
        case let .headline(color, lineLimit): (.headline, color, lineLimit)
        case let .body(color, lineLimit): (.body, color, lineLimit)
        case let .callout(color, lineLimit): (.callout, color, lineLimit)
        case let .subheadline(color, lineLimit): (.subheadline, color, lineLimit)
        case let .footnote(color, lineLimit): (.footnote, color, lineLimit)
        case let .caption1(color, lineLimit): (.caption1, color, lineLimit)
        case let .caption2(color, lineLimit): (.caption2, color, lineLimit)
        }
    }

    var spec: TextStyleSpec { parts.spec }
}

/// The fixed metrics behind one text style, at the default Dynamic Type size (Large).
struct TextStyleSpec: Sendable, Equatable {
    let name: String
    let size: CGFloat
    let lineHeight: CGFloat
    let tracking: CGFloat
    let uppercase: Bool
    let design: TextDesign
    /// The system style this one scales with.
    let scalesWith: AppleTextStyle
    /// Weight when drawn in SF Pro (the system design, or brand at accessibility sizes).
    let systemWeight: SystemWeight
    /// Archivo Expanded face when drawn in the brand design.
    let brandFont: BrandFont

    static let extraLargeTitle: TextStyleSpec = TextStyleSpec(name: "extraLargeTitle", size: 52, lineHeight: 52, tracking: -1.0, uppercase: false, design: .brand, scalesWith: .largeTitle, systemWeight: .bold, brandFont: .extraBold)
    static let largeTitle: TextStyleSpec = TextStyleSpec(name: "largeTitle", size: 34, lineHeight: 41, tracking: -0.4, uppercase: true, design: .brand, scalesWith: .largeTitle, systemWeight: .bold, brandFont: .extraBold)
    static let title1: TextStyleSpec = TextStyleSpec(name: "title1", size: 28, lineHeight: 34, tracking: -0.3, uppercase: false, design: .brand, scalesWith: .title1, systemWeight: .bold, brandFont: .extraBold)
    static let title2: TextStyleSpec = TextStyleSpec(name: "title2", size: 22, lineHeight: 28, tracking: -0.2, uppercase: true, design: .brand, scalesWith: .title2, systemWeight: .bold, brandFont: .extraBold)
    static let title3: TextStyleSpec = TextStyleSpec(name: "title3", size: 20, lineHeight: 25, tracking: 0, uppercase: false, design: .brand, scalesWith: .title3, systemWeight: .semibold, brandFont: .bold)
    static let headline: TextStyleSpec = TextStyleSpec(name: "headline", size: 17, lineHeight: 22, tracking: 0, uppercase: false, design: .system, scalesWith: .headline, systemWeight: .semibold, brandFont: .bold)
    static let body: TextStyleSpec = TextStyleSpec(name: "body", size: 17, lineHeight: 22, tracking: 0, uppercase: false, design: .system, scalesWith: .body, systemWeight: .regular, brandFont: .bold)
    static let callout: TextStyleSpec = TextStyleSpec(name: "callout", size: 16, lineHeight: 21, tracking: 0, uppercase: false, design: .system, scalesWith: .callout, systemWeight: .regular, brandFont: .bold)
    static let subheadline: TextStyleSpec = TextStyleSpec(name: "subheadline", size: 15, lineHeight: 20, tracking: 0, uppercase: false, design: .system, scalesWith: .subheadline, systemWeight: .semibold, brandFont: .bold)
    static let footnote: TextStyleSpec = TextStyleSpec(name: "footnote", size: 13, lineHeight: 18, tracking: 0, uppercase: false, design: .system, scalesWith: .footnote, systemWeight: .regular, brandFont: .bold)
    static let caption1: TextStyleSpec = TextStyleSpec(name: "caption1", size: 12, lineHeight: 16, tracking: 0, uppercase: false, design: .system, scalesWith: .caption1, systemWeight: .regular, brandFont: .bold)
    static let caption2: TextStyleSpec = TextStyleSpec(name: "caption2", size: 11, lineHeight: 13, tracking: 0.8, uppercase: true, design: .mono, scalesWith: .caption2, systemWeight: .semibold, brandFont: .bold)
}
