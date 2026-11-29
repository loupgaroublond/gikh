// swift-tools-version: 6.4
import PackageDescription

// W07.8 (task 0105, D-0057 item 5): real calls through the generated library. It depends on the root package
// by path and on the umbrella product ביבליאָטעק only. scripts/checks/W07.8.sh copies this package to a temporary
// directory, points the path dependency at the repository it checks, writes Sources/calls/Yiddish.swift from
// templates/Yiddish.swift.in and bibliotek/manifest.yaml, writes Sources/sweep/main.swift and
// Sources/sweepcontrol/main.swift (the label-free initializer sweep and its control), builds and runs `calls`
// (a command-line program: no window, no App) and builds the two sweep targets.
let package = Package(
    name: "bibliotek-calls",
    platforms: [.macOS("27.0")],
    dependencies: [.package(name: "gikh", path: "../..")],
    targets: [
        // English calls (a library target, built and reported on its own).
        .target(
            name: "englishcalls",
            dependencies: [.product(name: "ביבליאָטעק", package: "gikh")],
            swiftSettings: [.treatAllWarnings(as: .error)]
        ),
        // Static members of classes through their Yiddish names (D-0058), built and reported on their own.
        .target(
            name: "classstatics",
            dependencies: [.product(name: "ביבליאָטעק", package: "gikh")],
            swiftSettings: [.treatAllWarnings(as: .error)]
        ),
        // The Yiddish calls and the program that compares both.
        .executableTarget(
            name: "calls",
            dependencies: ["englishcalls", "classstatics", .product(name: "ביבליאָטעק", package: "gikh")],
            swiftSettings: [.treatAllWarnings(as: .error)]
        ),
        // The sweep: label-free English initializer calls with `import ביבליאָטעק` only.
        .executableTarget(
            name: "sweep",
            dependencies: [.product(name: "ביבליאָטעק", package: "gikh")]
        ),
        // The control: the same calls with the English frameworks imported and no wrapper module. A call that
        // fails here is a synthesis failure of the check, not a finding.
        .executableTarget(
            name: "sweepcontrol",
            dependencies: [.product(name: "ביבליאָטעק", package: "gikh")]
        ),
    ]
)
