// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MobileDesignSystem",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "MobileDesignSystem", targets: ["MobileDesignSystem"]),
    ],
    targets: [
        .target(
            name: "MobileDesignSystem",
            resources: [
                .copy("Resources/Fonts"),
            ]
        ),
        .testTarget(
            name: "MobileDesignSystemTests",
            dependencies: ["MobileDesignSystem"]
        ),
    ]
)
