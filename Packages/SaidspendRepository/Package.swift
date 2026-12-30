// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SaidspendRepository",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "SaidspendRepository", targets: ["SaidspendRepository"]),
    ],
    dependencies: [
        .package(path: "../SaidspendModels"),
    ],
    targets: [
        .target(
            name: "SaidspendRepository",
            dependencies: [
                .product(name: "SaidspendModels", package: "SaidspendModels"),
            ]
        ),
        .testTarget(
            name: "SaidspendRepositoryTests",
            dependencies: ["SaidspendRepository"]
        ),
    ]
)
