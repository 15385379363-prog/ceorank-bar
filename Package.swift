// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "CEORankBar",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .executable(name: "CEORankBar", targets: ["CEORankBar"]),
    ],
    targets: [
        .executableTarget(
            name: "CEORankBar",
            path: "Sources/CEORankBar",
            swiftSettings: [
                .enableUpcomingFeature("StrictConcurrency"),
            ]),
    ])
