// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "ARSessionLite",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "ARSessionLite",
            targets: ["ARSessionLite"]),
    ],
    dependencies: [],
    targets: [
        .target(
            name: "ARSessionLite",
            dependencies: []
        ),
        .testTarget(
            name: "ARSessionLiteTests",
            dependencies: ["ARSessionLite"]
        ),
    ]
)
