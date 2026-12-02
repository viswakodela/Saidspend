import SwiftUI

public extension Color {
    /// The category colours by rank, biggest first: the accent, then five greys (`chart1`…`chart6`).
    static var chartPalette: [Color] {
        [
            .chart1,
            .chart2,
            .chart3,
            .chart4,
            .chart5,
            .chart6
        ]
    }
}
