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
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "CoreVoice", targets: ["CoreVoice"]),
    ],
    dependencies: [
        .package(path: "../SaidspendTestSupport"),
    ],
    targets: [
        .target(
            name: "CoreVoice",
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "CoreVoiceTests",
            dependencies: [
                "CoreVoice",
                .product(name: "SaidspendTestSupport", package: "SaidspendTestSupport"),
            ],
            swiftSettings: swiftSettings
        ),
    ]
)
