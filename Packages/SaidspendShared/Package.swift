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
        .package(path: "../SaidspendRepository"),
        .package(path: "../SaidspendPreviews"),
        .package(path: "../SaidspendTestSupport"),
    ],
    targets: [
        .target(
            name: "SaidspendShared",
            dependencies: [
                .product(name: "SaidspendRepository", package: "SaidspendRepository"),
            ],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "SaidspendSharedTests",
            dependencies: [
                "SaidspendShared",
                .product(name: "SaidspendRepository", package: "SaidspendRepository"),
                .product(name: "SaidspendPreviews", package: "SaidspendPreviews"),
                .product(name: "SaidspendTestSupport", package: "SaidspendTestSupport"),
            ],
            swiftSettings: swiftSettings
        ),
    ]
)
