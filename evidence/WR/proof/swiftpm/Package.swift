// swift-tools-version: 6.4
// The WR proof (docs/release.md §5, WR.2): a SwiftPM executable written in .gikh, outside the Gikh
// repository, that depends on the Gikh package and on one wrapper product, not on the umbrella.
// GIKH_PACKAGE is rewritten to the package's location by scripts/release/checks/WR.2.sh.
import PackageDescription

let package = Package(
    name: "hello",
    platforms: [.macOS("27.0")],
    dependencies: [.package(name: "gikh", path: "GIKH_PACKAGE")],
    targets: [
        .executableTarget(
            name: "hello",
            dependencies: [.product(name: "״יסוד", package: "gikh")],
            sources: ["."],
            swiftSettings: [.treatAllWarnings(as: .error)],
            plugins: [.plugin(name: "GikhPlugin", package: "gikh")]),
    ]
)
