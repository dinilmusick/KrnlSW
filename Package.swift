// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "KrnlSW",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "KrnlSW",
            targets: ["KrnlSW"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/dinilmusick/GutSW.git", branch: "main")
    ],
    targets: [
        .target(
            name: "KrnlSW",
            dependencies: [
                .product(name: "GutSW", package: "GutSW")
            ]
        ),
        .testTarget(
            name: "KrnlSWTests",
            dependencies: ["KrnlSW", .product(name: "GutSW", package: "GutSW")]
        )
    ]
)
