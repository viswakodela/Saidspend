import SwiftUI

/// The Dusk brand gradients. Use them sparingly, for big moments only.
enum GradientStops {
    /// Lavender → rose → peach.
    static var accent: [Color] {
        [
            Color(light: RGBA(0xCBB9F2), dark: RGBA(0xA897EE)),
            Color(light: RGBA(0xEDB8D3), dark: RGBA(0xE59CC1)),
            Color(light: RGBA(0xF7CFB5), dark: RGBA(0xF2B994)),
        ]
    }

    /// Soft lavender fading into the page background.
    static var wash: [Color] {
        [
            Color(light: RGBA(0xECE6F4), dark: RGBA(0x1C1824)),
            Color(light: RGBA(0xF3EFE7), dark: RGBA(0x0F0E0D)),
        ]
    }
}

public extension Gradient {
    /// Dusk: lavender → rose → peach. Use it for Swift Charts marks that need a `Gradient`.
    static var accentGradient: Gradient { Gradient(colors: GradientStops.accent) }

    /// The lavender wash at the top of Home.
    static var backgroundWash: Gradient { Gradient(colors: GradientStops.wash) }
}

public extension ShapeStyle where Self == LinearGradient {
    /// Dusk at 135°: mic button, today's bar, the Month tile, category tags, onboarding cards.
    static var accentGradient: LinearGradient {
        LinearGradient(gradient: .accentGradient, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// Lavender fade from the top of Home down into `systemBackground`.
    static var backgroundWash: LinearGradient {
        LinearGradient(gradient: .backgroundWash, startPoint: .top, endPoint: .bottom)
    }
}
