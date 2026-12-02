// swift-tools-version: 6.4
import PackageDescription

// Tasks 0146 and 0155 (D-0120): a command-line target whose only source is one .gikh file that calls the
// wrappers of SwiftUI's `tag(_:includeOptional:)` and `task(name:priority:file:line:_:)` and prints the
// types of the views (nothing is shown; no window). It links only if the build adds the anchors.
// Tests/Fixtures/T0155/check.sh builds a temporary copy with SwiftPM and, through xcode/, with Xcode
// (Debug and Release).
let package = Package(
    name: "t0155-anchors",
    platforms: [.macOS("27.0")],
    dependencies: [.package(name: "gikh", path: "../../../..")],
    targets: [
        .executableTarget(
            name: "views",
            dependencies: [.product(name: "ביבליאָטעק", package: "gikh")],
            sources: ["main.gikh"],
            swiftSettings: [.treatAllWarnings(as: .error)],
            plugins: [.plugin(name: "GikhPlugin", package: "gikh")]
        ),
    ]
)
