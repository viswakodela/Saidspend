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
    name: "SaidspendSharedUI",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "SaidspendSharedUI", targets: ["SaidspendSharedUI"]),
    ],
    dependencies: [
        .package(path: "../MobileDesignSystem"),
        .package(path: "../SaidspendPreviews"),
        .package(path: "../SaidspendRepository"),
        .package(path: "../SaidspendShared"),
        .package(path: "../SaidspendTestSupport"),
    ],
    targets: [
        .target(
            name: "SaidspendSharedUI",
            dependencies: [
                .product(name: "MobileDesignSystem", package: "MobileDesignSystem"),
                .product(name: "SaidspendPreviews", package: "SaidspendPreviews"),
                .product(name: "SaidspendRepository", package: "SaidspendRepository"),
                .product(name: "SaidspendShared", package: "SaidspendShared"),
            ],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "SaidspendSharedUITests",
            dependencies: [
                "SaidspendSharedUI",
                .product(name: "SaidspendPreviews", package: "SaidspendPreviews"),
                .product(name: "SaidspendRepository", package: "SaidspendRepository"),
                .product(name: "SaidspendTestSupport", package: "SaidspendTestSupport"),
            ],
            swiftSettings: swiftSettings
        ),
    ]
)
