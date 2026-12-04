// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "NezhaCyberDevToolKit",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "NezhaCyberDevToolKit", targets: ["NezhaCyberDevToolKit"])
    ],
    targets: [
        .executableTarget(
            name: "NezhaCyberDevToolKit",
            path: "Sources/NezhaCyberDevToolKit"
        ),
        .testTarget(
            name: "NezhaCyberDevToolKitTests",
            dependencies: ["NezhaCyberDevToolKit"],
            path: "Tests/NezhaCyberDevToolKitTests"
        )
    ]
)
