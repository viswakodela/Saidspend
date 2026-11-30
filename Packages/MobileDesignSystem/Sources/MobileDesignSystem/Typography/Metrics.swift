import SwiftUI
import UIKit

/// Apple's built-in text styles, used to scale each Saidspend style with Dynamic Type.
enum AppleTextStyle: Sendable {
    case largeTitle, title1, title2, title3, headline, body, callout, subheadline, footnote, caption1, caption2

    var uiTextStyle: UIFont.TextStyle {
        switch self {
        case .largeTitle: .largeTitle
        case .title1: .title1
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .body: .body
        case .callout: .callout
        case .subheadline: .subheadline
        case .footnote: .footnote
        case .caption1: .caption1
        case .caption2: .caption2
        }
    }
}

/// The SF Pro weights the styles use.
enum SystemWeight: Sendable {
    case regular, semibold, bold, heavy

    var font: Font.Weight {
        switch self {
        case .regular: .regular
        case .semibold: .semibold
        case .bold: .bold
        case .heavy: .heavy
        }
    }

    var uiFont: UIFont.Weight {
        switch self {
        case .regular: .regular
        case .semibold: .semibold
        case .bold: .bold
        case .heavy: .heavy
        }
    }
}

/// The bundled font faces, by PostScript name.
enum BrandFont: String, CaseIterable, Sendable {
    case extraBold = "ArchivoExpanded-ExtraBold"
    case bold = "ArchivoExpanded-Bold"
}

enum MonoFont {
    static let semiBold: String = "JetBrainsMono-SemiBold"
}
