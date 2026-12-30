// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "SaidspendTestSupport",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "SaidspendTestSupport", targets: ["SaidspendTestSupport"]),
    ],
    targets: [
        .target(name: "SaidspendTestSupport"),
    ]
)
