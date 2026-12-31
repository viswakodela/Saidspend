// swift-tools-version: 6.2

import PackageDescription

// The same settings as the app target.
let swiftSettings: [SwiftSetting] = [
    .defaultIsolation(MainActor.self),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility"),
]

let package = Package(
    name: "CoreNavigation",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "CoreNavigation", targets: ["CoreNavigation"]),
    ],
    targets: [
        .target(
            name: "CoreNavigation",
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "CoreNavigationTests",
            dependencies: [
                "CoreNavigation",
            ],
            swiftSettings: swiftSettings
        ),
    ]
)
