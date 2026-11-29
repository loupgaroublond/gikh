// swift-tools-version: 6.4
import PackageDescription

// W07.2: a client of the generated library. It depends on the root package by path and imports only the
// umbrella module ביבליאָטעק. The check scripts/checks/W07.2.sh copies this package to a temporary directory,
// points the path dependency at the repository it checks, and writes Sources/client/main.swift (plus one
// file per declared re-export) from bibliotek/manifest.yaml. It is only built, never run.
let package = Package(
    name: "bibliotek-client",
    platforms: [.macOS("27.0")],
    dependencies: [.package(name: "gikh", path: "../..")],
    targets: [
        .executableTarget(
            name: "client",
            dependencies: [.product(name: "ביבליאָטעק", package: "gikh")],
            swiftSettings: [.treatAllWarnings(as: .error)]
        ),
    ]
)
