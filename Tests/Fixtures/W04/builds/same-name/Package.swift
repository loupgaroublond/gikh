// swift-tools-version: 6.4
import PackageDescription

// Task 0016 (D-0067): a target with A/x.gikh and B/x.gikh, two .gikh files with one base name.
// It must fail to build with one error naming both files, and nothing generated.
// scripts/checks/W04.10.sh builds a temporary copy (also with the second file renamed X.gikh, and
// with NFC/NFD names); xcode/ builds the same sources through Xcode.
let package = Package(
    name: "same-name",
    platforms: [.macOS("27.0")],
    dependencies: [
        .package(name: "gikh", path: "../../../../.."),
        .package(name: "wrapper", path: "../wrapper"),
    ],
    targets: [
        .executableTarget(
            name: "same",
            dependencies: [.product(name: "״פרוב־יסוד", package: "wrapper")],
            sources: ["main.gikh", "A", "B"],
            swiftSettings: [.treatAllWarnings(as: .error)],
            plugins: [.plugin(name: "GikhPlugin", package: "gikh")]
        ),
    ]
)
