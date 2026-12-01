import SwiftUI
import Testing
import UIKit
@testable import MobileDesignSystem

@MainActor
@Suite("Colour tokens")
struct ColorTokenTests {
    // 40 solid tokens plus 2 gradients make the 42 on the palette board.
    @Test
    func allCases_hasFortySolidTokens() {
        // When
        let sut: [ColorToken] = makeSUT()

        // Then
        #expect(sut.count == 40)
    }

    @Test(arguments: ColorToken.allCases)
    func color_resolvesToItsLightAndDarkValues(token: ColorToken) {
        // Given
        let sut: UIColor = makeSUT(colorFor: token)

        // When
        let light: UIColor = sut.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
        let dark: UIColor = sut.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark))

        // Then
        #expect(components(of: light) == rounded(token.values.light))
        #expect(components(of: dark) == rounded(token.values.dark))
    }

    @Test
    func values_matchThePaletteBoard() {
        // When / Then
        #expect(makeSUT(valuesFor: .systemBackground).light == RGBA(0xF3EFE7))
        #expect(makeSUT(valuesFor: .systemBackground).dark == RGBA(0x0F0E0D))
        #expect(makeSUT(valuesFor: .secondaryLabel).light == RGBA(0x5E5A53))
        #expect(makeSUT(valuesFor: .secondaryLabel).dark == RGBA(0xA39E94))
        #expect(makeSUT(valuesFor: .secondarySystemBackground).dark == RGBA(0x1C1C1E))
        #expect(makeSUT(valuesFor: .scrim).dark == RGBA(0x000000, alpha: 0.62))
    }

    // MARK: - Helpers

    private func makeSUT() -> [ColorToken] {
        ColorToken.allCases
    }

    private func makeSUT(colorFor token: ColorToken) -> UIColor {
        UIColor(token.color)
    }

    private func makeSUT(valuesFor token: ColorToken) -> (light: RGBA, dark: RGBA) {
        token.values
    }

    private func components(of color: UIColor) -> [Int] {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        color.getRed(
            &red,
            green: &green,
            blue: &blue,
            alpha: &alpha
        )
        return [red, green, blue, alpha].map { Int(($0 * 255).rounded()) }
    }

    private func rounded(_ value: RGBA) -> [Int] {
        [value.red, value.green, value.blue, value.alpha].map { Int(($0 * 255).rounded()) }
    }
}
