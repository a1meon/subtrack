// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "system_proxy",
    platforms: [
        .iOS("17.0"),
        .macOS("14.0")
    ],
    products: [
        .library(name: "system-proxy", targets: ["system_proxy"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "system_proxy",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            linkerSettings: [
                .linkedFramework("CFNetwork")
            ]
        )
    ]
)
