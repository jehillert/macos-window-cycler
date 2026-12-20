// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WindowCycler",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "CycleCore"),
        .executableTarget(name: "WindowCycler", dependencies: ["CycleCore"]),
        .testTarget(name: "CycleCoreTests", dependencies: ["CycleCore"]),
    ]
)
