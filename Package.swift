// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "Harbor",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "harbor", targets: ["Harbor"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.8.0"),
        .package(url: "https://github.com/vapor/console-kit.git", from: "4.5.0"),
        .package(url: "https://github.com/pcbeard/linenoise-swift.git", branch: "UTF-8-support"),
        .package(url: "https://github.com/swiftlang/swift-subprocess.git", from: "1.0.2"),
    ],
    targets: [
        .executableTarget(
            name: "Harbor",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .product(name: "ConsoleKit", package: "console-kit"),
                .product(name: "LineNoise", package: "linenoise-swift"),
                .product(name: "Subprocess", package: "swift-subprocess"),
            ],
            resources: [
                .copy("Resources")
            ]
        ),
        .testTarget(
            name: "HarborTests",
            dependencies: [
                "Harbor",
                .product(name: "Subprocess", package: "swift-subprocess"),
            ],
            resources: [
                .copy("Fixtures")
            ]
        ),
    ]
)

