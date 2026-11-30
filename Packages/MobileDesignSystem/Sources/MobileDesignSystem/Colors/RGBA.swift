import SwiftUI
import UIKit

/// A colour value written as a 24-bit hex number plus opacity, the way the design boards list it.
struct RGBA: Equatable, Sendable {
    let red: Double
    let green: Double
    let blue: Double
    let alpha: Double

    init(_ hex: UInt32, alpha: Double = 1) {
        red = Double((hex >> 16) & 0xFF) / 255
        green = Double((hex >> 8) & 0xFF) / 255
        blue = Double(hex & 0xFF) / 255
        self.alpha = alpha
    }

    var uiColor: UIColor {
        UIColor(red: red, green: green, blue: blue, alpha: alpha)
    }
}

extension Color {
    /// A colour that resolves to `light` or `dark` from the current trait collection,
    /// so it follows light and dark mode everywhere SwiftUI and UIKit draw it.
    init(light: RGBA, dark: RGBA) {
        let lightColor: UIColor = light.uiColor
        let darkColor: UIColor = dark.uiColor
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? darkColor : lightColor
        })
    }
}
