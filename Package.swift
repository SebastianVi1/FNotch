// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "FNotch",
    platforms: [.macOS("27.0")],
    targets: [
        .target(name: "FNotchCore"),
        .executableTarget(name: "FNotch", dependencies: ["FNotchCore"]),
        .testTarget(name: "FNotchCoreTests", dependencies: ["FNotchCore"]),
    ]
)
