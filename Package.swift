// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "gikh",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "GikhCore", targets: ["GikhCore"]),
        .executable(name: "gikh", targets: ["gikh"]),
    ],
    targets: [
        .target(name: "GikhCore"),
        .executableTarget(name: "gikh", dependencies: ["GikhCore"]),
        .testTarget(name: "GikhCoreTests", dependencies: ["GikhCore"]),
    ]
)
