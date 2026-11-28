// swift-tools-version: 6.4
import PackageDescription

// W01.4: the only source of `hello` is a `.gikh` file, turned into Swift by GikhPlugin.
let package = Package(
    name: "plugin-hello",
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
