// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "oMLXInspector",
    platforms: [.macOS(.v15)],
    products: [.library(name: "InspectorCore", targets: ["InspectorCore"])],
    targets: [
        .target(name: "InspectorCore"),
        .executableTarget(name: "InspectorApp", dependencies: ["InspectorCore"]),
        .testTarget(name: "InspectorCoreTests", dependencies: ["InspectorCore"]),
        .testTarget(name: "InspectorAppTests", dependencies: ["InspectorApp", "InspectorCore"])
    ]
)
