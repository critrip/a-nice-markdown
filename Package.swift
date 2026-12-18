// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AnyDocNiceGui",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "AnyDocNiceGui", path: "Sources/AnyDocNiceGui")
    ]
)
