// swift-tools-version: 5.10
import PackageDescription

// For testing the rules and looking at the art without Xcode. The app itself is built from project.yml.
let package = Package(
    name: "Fathom",
    platforms: [.macOS(.v14), .iOS(.v17)],
    targets: [
        .target(name: "FathomCore", path: ".", sources: ["Core", "Art"]),
        .testTarget(name: "FathomCoreTests", dependencies: ["FathomCore"], path: "Tests"),
    ])
