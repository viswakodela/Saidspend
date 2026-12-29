import MobileDesignSystem
import SwiftUI
import Testing
import UIKit // rule-ok: only UIColor can load a named colour as optional and resolve it for light and dark

// The app tint lives in the asset catalog, so it can drift from the design system's token.
@Suite("Accent colour")
struct AccentColorTests {
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func accentColor_matchesTheTintColorToken(style: UIUserInterfaceStyle) throws {
        // Given
        let traits: UITraitCollection = UITraitCollection(userInterfaceStyle: style)
        let token: UIColor = UIColor(Color.tintColor)

        // When
        let sut: UIColor = try makeSUT()

        // Then
        #expect(components(of: sut.resolvedColor(with: traits)) == components(of: token.resolvedColor(with: traits)))
    }

    // MARK: - Helpers

    private func makeSUT() throws -> UIColor {
        try #require(UIColor(named: "AccentColor", in: .main, compatibleWith: nil))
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
}
