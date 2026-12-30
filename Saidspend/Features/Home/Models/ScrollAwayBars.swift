import CoreGraphics
import MobileDesignSystem

/// Decides when Home's bars get out of the way: hidden while moving down the list,
/// back as soon as the list moves up again.
///
/// It measures from the last place the list changed direction, so a small wobble of the
/// finger changes nothing. The bounce at either end doesn't count as scrolling.
struct ScrollAwayBars {
    private(set) var areHidden: Bool = false
    private var turningPoint: CGFloat = 0

    private static let distanceToHide: CGFloat = 30
    private static let distanceToShow: CGFloat = 20

    mutating func scroll(to distance: ScrollDistance) {
        let position: CGFloat = min(max(distance.current, 0), max(distance.end, 0))
        if areHidden {
            turningPoint = max(turningPoint, position)
            if position == 0 || turningPoint - position > Self.distanceToShow {
                areHidden = false
                turningPoint = position
            }
        } else {
            turningPoint = min(turningPoint, position)
            if position - turningPoint > Self.distanceToHide {
                areHidden = true
                turningPoint = position
            }
        }
    }
}
