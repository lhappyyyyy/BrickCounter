// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BrickCounter",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "BrickCounter",
            path: "BrickCounter",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "BrickCounterTests",
            dependencies: ["BrickCounter"],
            path: "BrickCounterTests"
        )
    ]
)
