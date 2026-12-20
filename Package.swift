// swift-tools-version:5.5
import PackageDescription

// The iOS reader. Swift Package Manager needs this file at the repository
// root; the sources live in ios/MagicBloxSwift.
let package = Package(
    name: "MagicBloxSwift",
    platforms: [
        .iOS(.v15)
    ],
    products: [
        .library(name: "MagicBloxSwift", targets: ["MagicBloxSwift"])
    ],
    dependencies: [
        .package(url: "https://github.com/roberthein/TinyConstraints.git", from: "4.0.2"),
        .package(url: "https://github.com/SDWebImage/SDWebImage.git", from: "5.21.0"),
    ],
    targets: [
        .target(
            name: "MagicBloxSwift",
            dependencies: [
                .product(name: "TinyConstraints", package: "TinyConstraints"),
                .product(name: "SDWebImage", package: "SDWebImage"),
            ],
            path: "ios/MagicBloxSwift",
            exclude: [
                "Info.plist",
                "MagicBloxSwift.h",
            ],
            resources: [
                .process("Assets.xcassets")
            ]
        )
    ],
    swiftLanguageVersions: [.v5]
)
