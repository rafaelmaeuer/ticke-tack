// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "TimePhraseEngine",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "TimePhraseEngine", targets: ["TimePhraseEngine"])
    ],
    targets: [
        .target(name: "TimePhraseEngine"),
        .testTarget(
            name: "TimePhraseEngineTests",
            dependencies: ["TimePhraseEngine"],
            resources: [.copy("Fixtures")]
        ),
    ],
    swiftLanguageModes: [.v6]
)
