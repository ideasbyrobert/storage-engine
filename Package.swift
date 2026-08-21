// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "StorageEngine",
    platforms: [
        .macOS("27.0")
    ],
    products: [
        .library(name: "PreRelational", targets: ["PreRelational"]),
        .library(name: "Relational", targets: ["Relational"])
    ],
    targets: [
        .target(
            name: "PreRelational",
            publicHeadersPath: "include"
        ),
        .target(
            name: "Relational",
            dependencies: ["PreRelational"]
        ),
        .testTarget(
            name: "PreRelationalTests",
            dependencies: ["PreRelational"]
        ),
        .testTarget(
            name: "RelationalTests",
            dependencies: ["PreRelational", "Relational"]
        ),
        .testTarget(
            name: "Study",
            dependencies: ["PreRelational"]
        )
    ]
)
