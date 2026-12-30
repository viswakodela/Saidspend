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
    name: "SaidspendShared",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "SaidspendShared", targets: ["SaidspendShared"]),
    ],
    dependencies: [
        .package(path: "../SaidspendModels"),
        .package(path: "../SaidspendRepository"),
        .package(path: "../SaidspendTestSupport"),
    ],
    targets: [
        .target(
            name: "SaidspendShared",
            dependencies: [
                .product(name: "SaidspendModels", package: "SaidspendModels"),
                .product(name: "SaidspendRepository", package: "SaidspendRepository"),
            ],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "SaidspendSharedTests",
            dependencies: [
                "SaidspendShared",
                .product(name: "SaidspendModels", package: "SaidspendModels"),
                .product(name: "SaidspendRepository", package: "SaidspendRepository"),
                .product(name: "SaidspendTestSupport", package: "SaidspendTestSupport"),
            ],
            swiftSettings: swiftSettings
        ),
    ]
)
