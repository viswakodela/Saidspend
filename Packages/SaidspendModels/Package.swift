// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SaidspendModels",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "SaidspendModels", targets: ["SaidspendModels"]),
    ],
    targets: [
        .target(name: "SaidspendModels"),
        .testTarget(
            name: "SaidspendModelsTests",
            dependencies: ["SaidspendModels"]
        ),
    ]
)
