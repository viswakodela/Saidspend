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
    dependencies: [
        .package(path: "../SaidspendRepository"),
        .package(path: "../SaidspendShared"),
    ],
    targets: [
        .target(
            name: "CoreNavigation",
            dependencies: [
                .product(name: "SaidspendRepository", package: "SaidspendRepository"),
                .product(name: "SaidspendShared", package: "SaidspendShared"),
            ],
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
