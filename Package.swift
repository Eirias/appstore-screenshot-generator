// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "ScreenshotGenerator",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(
            name: "ScreenshotGenerator",
            targets: ["ScreenshotGenerator"]
        ),
    ],
    targets: [
        .target(
            name: "ScreenshotGenerator"
        ),
        .testTarget(
            name: "ScreenshotGeneratorTests",
            dependencies: ["ScreenshotGenerator"]
        ),
    ]
)
