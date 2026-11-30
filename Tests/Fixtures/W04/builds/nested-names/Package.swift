// swift-tools-version: 6.4
import PackageDescription

// Task 0016 (D-0067): .gikh files in nested folders (A/, B/, ״טייל־ב/אינעווייניק/) with different
// base names. Each defines a function that prints one line; main.gikh calls them all.
// scripts/checks/W04.10.sh builds a temporary copy; xcode/ builds the same sources through Xcode.
let package = Package(
    name: "nested-names",
    platforms: [.macOS("27.0")],
    dependencies: [
        .package(name: "gikh", path: "../../../../.."),
        .package(name: "wrapper", path: "../wrapper"),
    ],
    targets: [
        .executableTarget(
            name: "nested",
            dependencies: [.product(name: "״פרוב־יסוד", package: "wrapper")],
            sources: ["main.gikh", "A", "B", "״טייל־ב"],
            swiftSettings: [.treatAllWarnings(as: .error)],
            plugins: [.plugin(name: "GikhPlugin", package: "gikh")]
        ),
    ]
)
