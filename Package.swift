// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "ProfileDeck",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "ProfileDeck", targets: ["ProfileDeck"]),
        .library(name: "ProfileDeckCore", targets: ["ProfileDeckCore"])
    ],
    targets: [
        .target(name: "ProfileDeckCore"),
        .executableTarget(name: "ProfileDeck", dependencies: ["ProfileDeckCore"]),
        .testTarget(name: "ProfileDeckCoreTests", dependencies: ["ProfileDeckCore"])
    ]
)
