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
    targets: [
        .target(
            name: "KrnlSW"
        ),
        .testTarget(
            name: "KrnlSWTests",
            dependencies: ["KrnlSW"]
        )
    ]
)
