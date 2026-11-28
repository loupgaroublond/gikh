// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "gikh",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "GikhCore", targets: ["GikhCore"]),
        .executable(name: "gikh", targets: ["gikh"]),
        .plugin(name: "GikhPlugin", targets: ["GikhPlugin"]),
    ],
    dependencies: [
        .package(url: "https://github.com/jpsim/Yams.git", exact: "6.2.2"),
    ],
    targets: [
        .target(name: "GikhCore", dependencies: [.product(name: "Yams", package: "Yams")]),
        .executableTarget(name: "gikh", dependencies: ["GikhCore"]),
        .plugin(name: "GikhPlugin", capability: .buildTool(), dependencies: ["gikh"]),
        .testTarget(name: "GikhCoreTests", dependencies: ["GikhCore"]),
    ]
)
