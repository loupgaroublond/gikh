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
        .package(url: "https://github.com/swiftlang/swift-syntax.git", exact: "604.0.0"),
    ],
    targets: [
        // libIndexStore through dlopen (docs/a-to-b.md §6.3, docs/tooling.md §3.2.1; task 0079).
        .target(name: "CIndexStore"),
        .target(
            name: "GikhCore",
            dependencies: [
                "CIndexStore",
                .product(name: "Yams", package: "Yams"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "SwiftParserDiagnostics", package: "swift-syntax"),
            ]),
        .executableTarget(name: "gikh", dependencies: ["GikhCore"]),
        .plugin(name: "GikhPlugin", capability: .buildTool(), dependencies: ["gikh"]),
        .testTarget(name: "GikhCoreTests", dependencies: ["GikhCore"]),
    ]
)
