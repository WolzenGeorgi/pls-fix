// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PlsFix",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(
            name: "PlsFix",
            path: "Sources/PlsFix"
        )
    ]
)
