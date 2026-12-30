import CoreGraphics
import MobileDesignSystem
import SaidspendTestSupport
import Testing
@testable import Saidspend

@Suite("Scroll away bars", .tags(.home))
struct ScrollAwayBarsTests {
    // MARK: - Hiding

    @Test
    func scroll_hidesTheBars_whenMovingDownTheList() {
        // When
        let sut: ScrollAwayBars = makeSUT(scrolledThrough: [0, 20, 40])

        // Then
        #expect(sut.areHidden)
    }

    @Test
    func scroll_keepsTheBars_afterASmallMove() {
        // When
        let sut: ScrollAwayBars = makeSUT(scrolledThrough: [0, 15, 30])

        // Then
        #expect(!sut.areHidden)
    }

    @Test
    func scroll_keepsTheBars_whenEverythingFitsOnScreen() {
        // When
        let sut: ScrollAwayBars = makeSUT(
            scrolledThrough: [0, 40, 80],
            end: 0
        )

        // Then
        #expect(!sut.areHidden)
    }

    // MARK: - Coming back

    @Test
    func scroll_showsTheBars_whenMovingBackUp() {
        // When
        let sut: ScrollAwayBars = makeSUT(scrolledThrough: [0, 300, 279])

        // Then
        #expect(!sut.areHidden)
    }

    @Test
    func scroll_keepsTheBarsHidden_afterASmallMoveBackUp() {
        // When
        let sut: ScrollAwayBars = makeSUT(scrolledThrough: [0, 300, 280])

        // Then
        #expect(sut.areHidden)
    }

    @Test
    func scroll_showsTheBars_atTheTop() {
        // When
        let sut: ScrollAwayBars = makeSUT(scrolledThrough: [0, 35, 18, 0])

        // Then
        #expect(!sut.areHidden)
    }

    @Test
    func scroll_keepsTheBarsHidden_whenTheListBouncesAtTheBottom() {
        // When
        let sut: ScrollAwayBars = makeSUT(
            scrolledThrough: [0, 500, 580, 500],
            end: 500
        )

        // Then
        #expect(sut.areHidden)
    }

    @Test
    func scroll_hidesTheBarsAgain_afterTheyCameBack() {
        // When
        let sut: ScrollAwayBars = makeSUT(scrolledThrough: [0, 300, 200, 240])

        // Then
        #expect(sut.areHidden)
    }

    // MARK: - Helpers

    private func makeSUT(
        scrolledThrough positions: [CGFloat],
        end: CGFloat = 1_000
    ) -> ScrollAwayBars {
        var sut: ScrollAwayBars = ScrollAwayBars()
        for position in positions {
            sut.scroll(to: ScrollDistance(current: position, end: end))
        }
        return sut
    }
}
