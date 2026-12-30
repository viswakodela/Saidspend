import CoreGraphics

// How far a list is scrolled: 0 at the top, `end` at the bottom.
struct ScrollDistance: Equatable {
    let current: CGFloat
    let end: CGFloat
}
