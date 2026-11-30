// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SaidspendRepository",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "SaidspendRepository", targets: ["SaidspendRepository"]),
    ],
    targets: [
        .target(name: "SaidspendRepository"),
        .testTarget(
            name: "SaidspendRepositoryTests",
            dependencies: ["SaidspendRepository"]
        ),
    ]
)
