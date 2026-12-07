// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "FinderKit",
    platforms: [.macOS(.v13)],
    products: [.library(name: "FinderKitCore", targets: ["FinderKitCore"])],
    targets: [
        .target(name: "FinderKitCore"),
        .testTarget(name: "FinderKitCoreTests", dependencies: ["FinderKitCore"])
    ]
)
