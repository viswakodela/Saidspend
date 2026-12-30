import SaidspendTestSupport
import Testing
import UIKit // rule-ok: the tab bar slide is a UIKit bridge
@testable import MobileDesignSystem

@Suite("Tab bar slide", .tags(.home))
struct TabBarSlideTests {
    private let tabBarController: UITabBarController = UITabBarController()

    // Where UIKit puts the tab bar on an iPhone 17.
    private let place: CGRect = CGRect(
        x: 0,
        y: 791,
        width: 402,
        height: 83
    )

    private var tabBar: UITabBar {
        tabBarController.tabBar
    }

    @Test
    func isAway_movesTheTabBarOffTheScreen() {
        // Given
        let sut: TabBarSliderViewController = makeSUT()

        // When
        sut.isAway = true

        // Then
        #expect(topOfWhatShows >= place.maxY)
    }

    // UIKit places the tab bar again on the way back from a screen that hides it.
    @Test
    func isAway_keepsTheTabBarOffTheScreen_whenUIKitPlacesItAgain() {
        // Given
        let sut: TabBarSliderViewController = makeSUT()
        sut.isAway = true

        // When
        tabBar.frame = place

        // Then
        #expect(topOfWhatShows >= place.maxY)
    }

    @Test
    func isAway_bringsTheTabBarBackToItsPlace_afterUIKitPlacedItAgain() {
        // Given
        let sut: TabBarSliderViewController = makeSUT()
        sut.isAway = true
        tabBar.frame = place

        // When
        sut.isAway = false

        // Then
        #expect(tabBar.frame == place)
        #expect(topOfWhatShows == place.minY)
    }

    @Test
    func isAway_letsTapsThrough_onlyWhileTheTabBarIsAway() {
        // Given
        let sut: TabBarSliderViewController = makeSUT()

        // When
        sut.isAway = true

        // Then
        #expect(!tabBar.isUserInteractionEnabled)

        // When
        sut.isAway = false

        // Then
        #expect(tabBar.isUserInteractionEnabled)
    }

    // MARK: - Helpers

    // The top of the tab bar's buttons, which sit at the bar's own zero.
    private var topOfWhatShows: CGFloat {
        tabBar.convert(CGPoint.zero, to: tabBarController.view).y
    }

    private func makeSUT() -> TabBarSliderViewController {
        let sut: TabBarSliderViewController = TabBarSliderViewController()
        tabBarController.viewControllers = [sut]
        tabBar.frame = place
        return sut
    }
}
