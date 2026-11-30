import SwiftUI
import Testing
import UIKit
@testable import MobileDesignSystem

@MainActor
@Suite("Colour tokens")
struct ColorTokenTests {
    @Test("There are 40 solid tokens, which with 2 gradients makes the 42 on the palette board")
    func tokenCount() {
        #expect(ColorToken.allCases.count == 40)
    }

    @Test("Each token resolves to its light and dark value", arguments: ColorToken.allCases)
    func resolvesBothModes(token: ColorToken) {
        let uiColor: UIColor = UIColor(token.color)
        let light: UIColor = uiColor.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
        let dark: UIColor = uiColor.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark))
        #expect(components(of: light) == rounded(token.values.light))
        #expect(components(of: dark) == rounded(token.values.dark))
    }

    @Test("Spot-check values from the palette board")
    func spotCheck() {
        #expect(ColorToken.systemBackground.values.light == RGBA(0xF3EFE7))
        #expect(ColorToken.systemBackground.values.dark == RGBA(0x0F0E0D))
        #expect(ColorToken.secondaryLabel.values.light == RGBA(0x5E5A53))
        #expect(ColorToken.secondaryLabel.values.dark == RGBA(0xA39E94))
        #expect(ColorToken.secondarySystemBackground.values.dark == RGBA(0x1C1C1E))
        #expect(ColorToken.scrim.values.dark == RGBA(0x000000, alpha: 0.62))
    }

    private func components(of color: UIColor) -> [Int] {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return [r, g, b, a].map { Int(($0 * 255).rounded()) }
    }

    private func rounded(_ value: RGBA) -> [Int] {
        [value.red, value.green, value.blue, value.alpha].map { Int(($0 * 255).rounded()) }
    }
}
