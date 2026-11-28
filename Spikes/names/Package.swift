// swift-tools-version: 6.4
import PackageDescription

// W01.1–W01.3: module, target and type names with Hebrew letters, a leading ״ (U+05F4)
// and an internal ־ (U+05BE). The Yiddish words are throwaway placeholders.
let package = Package(
    name: "names",
    platforms: [.macOS("27.0")],
    targets: [
        .target(name: "״פרוב־מאדול"),
        .target(name: "״יסוד"),
        .executableTarget(
            name: "פרוב",
            dependencies: ["״פרוב־מאדול", "״יסוד"],
            swiftSettings: [.unsafeFlags([
                "-module-alias", "״פרוב־מאדול=_פרוב_מאדול",
                "-module-alias", "״יסוד=_יסוד",
            ])]
        ),
    ]
)
