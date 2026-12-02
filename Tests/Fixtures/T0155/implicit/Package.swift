// swift-tools-version: 6.4
import PackageDescription

// Task 0155: a target whose only source is one .gikh file with no import line that uses a Yiddish
// standard-library name (the sources of Spikes/bibliotek-implicit). Tests/Fixtures/T0155/check.sh builds a
// temporary copy with SwiftPM and, through xcode/, with Xcode. Under Xcode the plugin is told nothing about
// the target's package products, which is why this failed (evidence/W09/0146-0155-tests-report.md).
let package = Package(
    name: "t0155-implicit",
    platforms: [.macOS("27.0")],
    dependencies: [.package(name: "gikh", path: "../../../..")],
    targets: [
        .executableTarget(
            name: "hello",
            dependencies: [.product(name: "ביבליאָטעק", package: "gikh")],
            sources: ["main.gikh"],
            swiftSettings: [.treatAllWarnings(as: .error)],
            plugins: [.plugin(name: "GikhPlugin", package: "gikh")]
        ),
    ]
)
