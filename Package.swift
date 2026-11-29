// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "gikh",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "GikhCore", targets: ["GikhCore"]),
        .executable(name: "gikh", targets: ["gikh"]),
        .plugin(name: "GikhPlugin", targets: ["GikhPlugin"]),
        // ביבליאָטעק, the generated Yiddish wrapper library (docs/bibliotek-generator.md §8.3).
        .library(name: "ביבליאָטעק", targets: ["ביבליאָטעק"]),
    ],
    dependencies: [
        .package(url: "https://github.com/jpsim/Yams.git", exact: "6.2.2"),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", exact: "604.0.0"),
        // A URL dependency, not a path: see docs/bibliotek-generator.md §3.3.
        .package(url: "https://github.com/apple/swift-argument-parser.git", exact: "1.8.2"),
    ],
    targets: [
        // libIndexStore through dlopen (docs/a-to-b.md §6.3, docs/tooling.md §3.2.1; task 0079).
        .target(name: "CIndexStore"),
        .target(
            name: "GikhCore",
            dependencies: [
                "CIndexStore",
                .product(name: "Yams", package: "Yams"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "SwiftParserDiagnostics", package: "swift-syntax"),
            ]),
        .executableTarget(name: "gikh", dependencies: ["GikhCore"]),
        .plugin(name: "GikhPlugin", capability: .buildTool(), dependencies: ["gikh"]),
        .testTarget(name: "GikhCoreTests", dependencies: ["GikhCore"]),
        // ביבליאָטעק: one wrapper module per group of bibliotek/config.yaml, in its order, then the
        // umbrella. Generated sources (`gikh bridge --generate`); W07.2 compares these targets
        // with bibliotek/manifest.yaml.
        .target(
            name: "״גיך", dependencies: [],
            path: "Sources/ביבליאָטעק/״גיך"),
        .target(
            name: "״אָביעקטיוו־צע", dependencies: ["״גיך"],
            path: "Sources/ביבליאָטעק/״אָביעקטיוו־צע"),
        .target(
            name: "״יסוד", dependencies: ["״גיך", "״אָביעקטיוו־צע", "״באַאָבאַכטונג"],
            path: "Sources/ביבליאָטעק/״יסוד"),
        .target(
            name: "״באַאָבאַכטונג", dependencies: ["״גיך"],
            path: "Sources/ביבליאָטעק/״באַאָבאַכטונג"),
        .target(
            name: "״קערן־גראַפֿיק", dependencies: ["״יסוד"],
            path: "Sources/ביבליאָטעק/״קערן־גראַפֿיק"),
        .target(
            name: "״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן", dependencies: ["״יסוד"],
            path: "Sources/ביבליאָטעק/״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן"),
        .target(
            name: "״סימבאָלן", dependencies: ["״יסוד"],
            path: "Sources/ביבליאָטעק/״סימבאָלן"),
        .target(
            name: "״גיך־ו״י", dependencies: ["״יסוד", "״קערן־גראַפֿיק", "״באַאָבאַכטונג", "״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן", "״סימבאָלן"],
            path: "Sources/ביבליאָטעק/״גיך־ו״י"),
        .target(
            name: "״דיאַגראַמען", dependencies: ["״גיך־ו״י"],
            path: "Sources/ביבליאָטעק/״דיאַגראַמען"),
        .target(
            name: "״גיך־דאַטן", dependencies: ["״יסוד", "״באַאָבאַכטונג"],
            path: "Sources/ביבליאָטעק/״גיך־דאַטן"),
        .target(
            name: "״אַפּ־כּלים", dependencies: ["״יסוד", "״קערן־גראַפֿיק", "״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן"],
            path: "Sources/ביבליאָטעק/״אַפּ־כּלים"),
        .target(
            name: "״אַרגומענט־צעגלידערער", dependencies: ["״גיך", .product(name: "ArgumentParser", package: "swift-argument-parser")],
            path: "Sources/ביבליאָטעק/״אַרגומענט־צעגלידערער"),
        .target(
            name: "ביבליאָטעק",
            dependencies: ["״גיך", "״אָביעקטיוו־צע", "״יסוד", "״באַאָבאַכטונג", "״קערן־גראַפֿיק", "״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן", "״סימבאָלן", "״גיך־ו״י", "״דיאַגראַמען", "״גיך־דאַטן", "״אַפּ־כּלים", "״אַרגומענט־צעגלידערער"],
            path: "Sources/ביבליאָטעק/ביבליאָטעק"),
    ]
)
