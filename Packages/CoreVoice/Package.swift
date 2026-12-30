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
    name: "CoreVoice",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "CoreVoice", targets: ["CoreVoice"]),
    ],
    dependencies: [
        .package(path: "../SaidspendRepository"),
        .package(path: "../SaidspendShared"),
    ],
    targets: [
        .target(
            name: "CoreVoice",
            dependencies: [
                .product(name: "SaidspendRepository", package: "SaidspendRepository"),
                .product(name: "SaidspendShared", package: "SaidspendShared"),
            ],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "CoreVoiceTests",
            dependencies: [
                "CoreVoice",
                .product(name: "SaidspendRepository", package: "SaidspendRepository"),
            ],
            swiftSettings: swiftSettings
        ),
    ]
)
