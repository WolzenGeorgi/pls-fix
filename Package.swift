// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PlsFix",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "PlsFixCore", path: "Sources/PlsFixCore"),
        .target(name: "PlsFixMCPCore", path: "Sources/PlsFixMCPCore"),
        .executableTarget(
            name: "PlsFix",
            dependencies: ["PlsFixCore"],
            path: "Sources/PlsFix"
        ),
        .executableTarget(
            name: "PlsFixMCP",
            dependencies: ["PlsFixMCPCore"],
            path: "Sources/PlsFixMCP"
        ),
        .testTarget(
            name: "PlsFixCoreTests",
            dependencies: ["PlsFixCore"],
            path: "Tests/PlsFixCoreTests"
        ),
        .testTarget(
            name: "PlsFixMCPTests",
            dependencies: ["PlsFixMCPCore"],
            path: "Tests/PlsFixMCPTests"
        ),
    ]
)
