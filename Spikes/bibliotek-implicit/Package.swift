// swift-tools-version: 6.4
import PackageDescription

// W07.2 step 4: a target whose only source is one .gikh file, with no import line, that uses a Yiddish
// standard-library name. It builds only if the plugin adds _GikhImplicitImports.swift (BG section 16.1 item 3).
// scripts/checks/W07.2.sh builds a copy of this package in a temporary directory (path dependency rewritten).
let package = Package(
    name: "bibliotek-implicit",
    platforms: [.macOS("27.0")],
    dependencies: [.package(name: "gikh", path: "../..")],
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
