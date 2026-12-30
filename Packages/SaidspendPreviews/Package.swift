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
    name: "SaidspendPreviews",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "SaidspendPreviews", targets: ["SaidspendPreviews"]),
    ],
    dependencies: [
        .package(path: "../MobileDesignSystem"),
        .package(path: "../SaidspendModels"),
        .package(path: "../SaidspendRepository"),
        .package(path: "../SaidspendStoreSwiftData"),
    ],
    targets: [
        .target(
            name: "SaidspendPreviews",
            dependencies: [
                .product(name: "MobileDesignSystem", package: "MobileDesignSystem"),
                .product(name: "SaidspendModels", package: "SaidspendModels"),
                .product(name: "SaidspendRepository", package: "SaidspendRepository"),
                .product(name: "SaidspendStoreSwiftData", package: "SaidspendStoreSwiftData"),
            ],
            swiftSettings: swiftSettings
        ),
    ]
)
