// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Parallaxer",
    platforms: [.macOS(.v10_15), .iOS(.v13)],
    products: [
        .library(name: "ParallaxerSwiftUI", targets: ["ParallaxerSwiftUI"]),
        .library(name: "ParallaxerCombine", targets: ["ParallaxerCombine"]),
        .library(name: "Parallaxer", targets: ["Parallaxer"]),
        .library(name: "ParallaxerRxSwift", targets: ["ParallaxerRxSwift"])
    ],
    dependencies: [
        .package(url: "https://github.com/ReactiveX/RxSwift.git", from: "6.9.0")
    ],
    targets: [
        .testTarget(name: "JointImportTests", dependencies: [
            "Parallaxer", "ParallaxerRxSwift", "ParallaxerCombine",
            .product(name: "RxSwift", package: "RxSwift")
        ], path: "Example/Tests/Joint"),
        .target(name: "ParallaxerSwiftUI", dependencies: ["Parallaxer"], path: "Sources/SwiftUI"),
        .testTarget(name: "SwiftUIAdapterTests", dependencies: ["Parallaxer", "ParallaxerSwiftUI"],
                    path: "Example/Tests/SwiftUI"),
        .target(name: "ParallaxerCombine", dependencies: ["Parallaxer"], path: "Sources/Combine"),
        .testTarget(name: "CombineAdapterTests", dependencies: ["Parallaxer", "ParallaxerCombine"],
                    path: "Example/Tests/Combine"),
        .target(name: "Parallaxer", path: "Sources/Base"),
        .target(name: "ParallaxerRxSwift", dependencies: [
            "Parallaxer", .product(name: "RxSwift", package: "RxSwift")
        ], path: "Sources/RxSwift"),
        .testTarget(name: "BaseTests", dependencies: ["Parallaxer"],
                    path: "Example/Tests/Base"),
        .testTarget(name: "RxAdapterTests", dependencies: [
            "Parallaxer", "ParallaxerRxSwift",
            .product(name: "RxSwift", package: "RxSwift"),
            .product(name: "RxBlocking", package: "RxSwift")
        ], path: "Example/Tests/Rx")
    ],
    swiftLanguageVersions: [.v5]
)
