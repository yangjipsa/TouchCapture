// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TouchCapture",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(
            name: "TouchCapture",
            path: "Sources/TouchCapture",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
