// swift-tools-version: 6.4
import PackageDescription

// W08.3: a Mode C build for `gikh audit --compiled`. The client target is one .gikh file in
// `gikh fmt` form; the wrapper module stands in for a ביבליאטעק module (the target is named with
// ״ and compiled as _פרוב, D-0022). Built with `swift build --enable-index-store`.
let package = Package(
    name: "audit-build",
    platforms: [.macOS("27.0")],
    dependencies: [
        .package(name: "gikh", path: "../../../.."),
    ],
    targets: [
        .target(name: "״פרוב"),
        .executableTarget(
            name: "קליענט",
            dependencies: ["״פרוב"],
            sources: ["main.gikh"],
            plugins: [.plugin(name: "GikhPlugin", package: "gikh")]
        ),
    ]
)
