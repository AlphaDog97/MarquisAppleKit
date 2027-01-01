// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MarquisAppleKit",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .watchOS(.v10)
    ],
    products: [
        .library(name: "AppCompanion", targets: ["AppCompanion"]),
        .library(name: "AppNumericMotion", targets: ["AppNumericMotion"]),
        .library(name: "AppCore", targets: ["AppCore"]),
        .library(name: "AppDesignTokens", targets: ["AppDesignTokens"]),
        .library(name: "AppDesignComponents", targets: ["AppDesignComponents"])
    ],
    targets: [
        .target(name: "AppCompanion"),
        .testTarget(name: "AppCompanionTests", dependencies: ["AppCompanion"]),
        .target(name: "AppNumericMotion"),
        .testTarget(name: "AppNumericMotionTests", dependencies: ["AppNumericMotion"]),
        .target(name: "AppCore"),
        .target(name: "AppDesignTokens"),
        .target(
            name: "AppDesignComponents",
            dependencies: ["AppCore", "AppDesignTokens"],
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "AppCoreTests",
            dependencies: ["AppCore"]
        ),
        .testTarget(
            name: "AppDesignTokensTests",
            dependencies: ["AppDesignTokens"]
        ),
        .testTarget(
            name: "AppDesignComponentsTests",
            dependencies: ["AppDesignComponents"]
        )
    ]
)
