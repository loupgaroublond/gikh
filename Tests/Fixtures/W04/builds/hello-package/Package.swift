// swift-tools-version: 6.4
import PackageDescription

// W04.3, W04.4, W04.6: an executable whose only source is a Mode B .gikh file, built through
// GikhPlugin, importing a Yiddish-named wrapper module.
let package = Package(
    name: "hello-package",
    platforms: [.macOS("27.0")],
    dependencies: [
        .package(name: "gikh", path: "../../../../.."),
        .package(name: "wrapper", path: "../wrapper"),
    ],
    targets: [
        .executableTarget(
            name: "hello",
            dependencies: [.product(name: "״פרוב־יסוד", package: "wrapper")],
            sources: ["main.gikh"],
            plugins: [.plugin(name: "GikhPlugin", package: "gikh")]
        ),
    ]
)
