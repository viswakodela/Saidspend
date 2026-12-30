// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SaidspendStoreSwiftData",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "SaidspendStoreSwiftData", targets: ["SaidspendStoreSwiftData"]),
    ],
    dependencies: [
        .package(path: "../SaidspendModels"),
        .package(path: "../SaidspendRepository"),
    ],
    targets: [
        .target(
            name: "SaidspendStoreSwiftData",
            dependencies: [
                .product(name: "SaidspendModels", package: "SaidspendModels"),
                .product(name: "SaidspendRepository", package: "SaidspendRepository"),
            ]
        ),
        .testTarget(
            name: "SaidspendStoreSwiftDataTests",
            dependencies: ["SaidspendStoreSwiftData"]
        ),
    ]
)
