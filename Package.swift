// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LumaClock",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "LumaClock", targets: ["LumaClock"])
    ],
    targets: [
        .target(
            name: "LumaClockKit",
            path: "Sources/LumaClockKit"
        ),
        .executableTarget(
            name: "LumaClock",
            dependencies: ["LumaClockKit"],
            path: "Sources/LumaClock"
        ),
        .testTarget(
            name: "LumaClockTests",
            dependencies: ["LumaClockKit"],
            path: "Tests/LumaClockTests"
        )
    ],
    swiftLanguageModes: [.v5]
)
