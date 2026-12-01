import SwiftUI
import Testing
import UIKit
@testable import MobileDesignSystem

@MainActor
@Suite("Typography")
struct TypographyTests {
    @Test
    func allStyles_useAppleNamesInSizeOrder() {
        // Given
        let sut: [AppTextStyle] = makeSUT()

        // When
        let names: [String] = sut.map(\.name)

        // Then
        #expect(names == [
            "extraLargeTitle",
            "largeTitle",
            "title1",
            "title2",
            "title3",
            "headline",
            "body",
            "callout",
            "subheadline",
            "footnote",
            "caption1",
            "caption2",
        ])
    }

    @Test
    func allStyles_matchAppleSizesAtLargeDynamicType() {
        // Given
        let sut: [AppTextStyle] = makeSUT()

        // When
        let sizes: [CGFloat] = sut.map(\.spec.size)

        // Then
        #expect(sizes == [52, 34, 28, 22, 20, 17, 17, 16, 15, 13, 12, 11])
    }

    @Test(arguments: ["ArchivoExpanded-ExtraBold", "ArchivoExpanded-Bold", "JetBrainsMono-SemiBold"])
    func registerFonts_makesBundledFontsAvailable(postScriptName: String) {
        // When
        DesignSystem.registerFonts()

        // Then
        #expect(FontRegistrar.isAvailable(postScriptName))
    }

    @Test(arguments: AppTextStyle.allStyles.map(\.spec))
    func resolve_usesDefaultSize_atLargeDynamicType(spec: TextStyleSpec) {
        // When
        let sut: ResolvedTextStyle = makeSUT(
            spec: spec,
            design: spec.design,
            dynamicTypeSize: .large
        )

        // Then
        #expect(abs(sut.pointSize - spec.size) < 0.5)
        #expect(sut.drawnDesign == spec.design)
    }

    @Test
    func resolve_growsWithDynamicType() {
        // Given
        let spec: TextStyleSpec = AppTextStyle.body().spec

        // When
        let largeSize: CGFloat = makeSUT(
            spec: spec,
            design: .system,
            dynamicTypeSize: .large
        ).pointSize
        let xxxLargeSize: CGFloat = makeSUT(
            spec: spec,
            design: .system,
            dynamicTypeSize: .xxxLarge
        ).pointSize

        // Then
        #expect(xxxLargeSize > largeSize)
    }

    @Test
    func resolve_switchesBrandToSystem_atAccessibilitySizes() {
        // Given
        let spec: TextStyleSpec = AppTextStyle.largeTitle().spec

        // When
        let sut: ResolvedTextStyle = makeSUT(
            spec: spec,
            design: .brand,
            dynamicTypeSize: .accessibility3
        )

        // Then
        #expect(sut.drawnDesign == .system)
        #expect(sut.pointSize <= spec.size * 1.35 + 0.01)
    }

    @Test
    func resolve_isUppercase_whenDesignIsMono() {
        // Given
        let spec: TextStyleSpec = AppTextStyle.body().spec

        // When
        let sut: ResolvedTextStyle = makeSUT(
            spec: spec,
            design: .mono,
            dynamicTypeSize: .large
        )

        // Then
        #expect(sut.uppercase)
    }

    @Test
    func body_keepsColorAndLineLimit() {
        // When
        let sut: AppTextStyle = makeSUT(bodyColor: .secondaryLabel, lineLimit: 2)

        // Then
        #expect(sut.lineLimit == 2)
        #expect(sut.color != nil)
    }

    @Test
    func body_hasNoColor_byDefault() {
        // When
        let sut: AppTextStyle = makeSUT(bodyColor: nil, lineLimit: nil)

        // Then
        #expect(sut.color == nil)
    }

    // MARK: - Helpers

    private func makeSUT() -> [AppTextStyle] {
        AppTextStyle.allStyles
    }

    private func makeSUT(
        spec: TextStyleSpec,
        design: TextDesign,
        dynamicTypeSize: DynamicTypeSize
    ) -> ResolvedTextStyle {
        ResolvedTextStyle(
            spec: spec,
            design: design,
            dynamicTypeSize: dynamicTypeSize
        )
    }

    private func makeSUT(bodyColor: Color?, lineLimit: Int?) -> AppTextStyle {
        AppTextStyle.body(color: bodyColor, lineLimit: lineLimit)
    }
}
