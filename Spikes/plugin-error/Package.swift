// swift-tools-version: 6.4
import PackageDescription

// W01.7 (swift build): the `.gikh` source has one deliberate error, and the compiler must name
// `main.gikh` and the line of the error through the `#sourceLocation` that GikhPlugin adds.
let package = Package(
    name: "plugin-error",
    platforms: [.macOS("27.0")],
    dependencies: [.package(name: "gikh", path: "../..")],
    targets: [
        .executableTarget(
            name: "hello",
            sources: ["main.gikh"],
            plugins: [.plugin(name: "GikhPlugin", package: "gikh")]
        ),
    ]
)
