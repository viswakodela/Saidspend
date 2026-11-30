import SwiftUI
import Testing
import UIKit
@testable import MobileDesignSystem

@MainActor
@Suite("Typography")
struct TypographyTests {
    @Test("There are twelve styles, using Apple's names in size order")
    func styleNames() {
        #expect(AppTextStyle.allStyles.map(\.name) == [
            "extraLargeTitle", "largeTitle", "title1", "title2", "title3", "headline",
            "body", "callout", "subheadline", "footnote", "caption1", "caption2",
        ])
    }

    @Test("Default sizes match Apple's at the Large Dynamic Type size")
    func defaultSizes() {
        #expect(AppTextStyle.allStyles.map(\.spec.size) == [52, 34, 28, 22, 20, 17, 17, 16, 15, 13, 12, 11])
    }

    @Test("Bundled fonts register", arguments: ["ArchivoExpanded-ExtraBold", "ArchivoExpanded-Bold", "JetBrainsMono-SemiBold"])
    func fontsRegister(postScriptName: String) {
        DesignSystem.registerFonts()
        #expect(FontRegistrar.isAvailable(postScriptName))
    }

    @Test("Styles resolve at their default size for the Large Dynamic Type size", arguments: AppTextStyle.allStyles.map(\.spec))
    func largeSize(spec: TextStyleSpec) {
        let resolved: ResolvedTextStyle = ResolvedTextStyle(spec: spec, design: spec.design, dynamicTypeSize: .large)
        #expect(abs(resolved.pointSize - spec.size) < 0.5)
        #expect(resolved.drawnDesign == spec.design)
    }

    @Test("Styles grow with Dynamic Type")
    func scales() {
        let spec: TextStyleSpec = AppTextStyle.body().spec
        let large: ResolvedTextStyle = ResolvedTextStyle(spec: spec, design: .system, dynamicTypeSize: .large)
        let xxxLarge: ResolvedTextStyle = ResolvedTextStyle(spec: spec, design: .system, dynamicTypeSize: .xxxLarge)
        #expect(xxxLarge.pointSize > large.pointSize)
    }

    @Test("Brand headings switch to SF Pro at accessibility sizes")
    func accessibilityFallback() {
        let spec: TextStyleSpec = AppTextStyle.largeTitle().spec
        let resolved: ResolvedTextStyle = ResolvedTextStyle(spec: spec, design: .brand, dynamicTypeSize: .accessibility3)
        #expect(resolved.drawnDesign == .system)
        #expect(resolved.pointSize <= spec.size * 1.35 + 0.01)
    }

    @Test("Mono is always uppercase")
    func monoUppercase() {
        let spec: TextStyleSpec = AppTextStyle.body().spec
        let resolved: ResolvedTextStyle = ResolvedTextStyle(spec: spec, design: .mono, dynamicTypeSize: .large)
        #expect(resolved.uppercase)
    }

    @Test("Colour and line limit pass through")
    func associatedValues() {
        let style: AppTextStyle = AppTextStyle.body(color: .secondaryLabel, lineLimit: 2)
        #expect(style.lineLimit == 2)
        #expect(style.color != nil)
        #expect(AppTextStyle.body().color == nil)
    }
}
