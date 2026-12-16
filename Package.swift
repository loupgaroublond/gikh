// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "gikh",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "GikhCore", targets: ["GikhCore"]),
        .executable(name: "gikh", targets: ["gikh"]),
        .plugin(name: "GikhPlugin", targets: ["GikhPlugin"]),
        // One product per wrapper module, named as the module: an app depends on exactly the
        // modules its files import (D-0147 item 2; docs/release.md §1.1).
        .library(name: "״גיך", targets: ["״גיך"]),
        .library(name: "״אָביעקטיװ־צע", targets: ["״אָביעקטיװ־צע"]),
        .library(name: "״יסוד", targets: ["״יסוד"]),
        .library(name: "״באַאָבאַכטונג", targets: ["״באַאָבאַכטונג"]),
        .library(name: "״קערן־גראַפֿיק", targets: ["״קערן־גראַפֿיק"]),
        .library(name: "״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן", targets: ["״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן"]),
        .library(name: "״סימבאָלן", targets: ["״סימבאָלן"]),
        .library(name: "״גיך־ו״י", targets: ["״גיך־ו״י"]),
        .library(name: "״דיאַגראַמען", targets: ["״דיאַגראַמען"]),
        .library(name: "״גיך־דאַטן", targets: ["״גיך־דאַטן"]),
        .library(name: "״אַפּ־כּלים", targets: ["״אַפּ־כּלים"]),
        .library(name: "״אַרגומענט־צעגלידערער", targets: ["״אַרגומענט־צעגלידערער"]),
        // The umbrella, kept until a task removes it with the locked checks that need it
        // (docs/release.md §1.1, choice C3; docs/bibliotek-generator.md §8.3).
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
        // with bibliotek/manifest.yaml. Each target is built in its manifest `languageMode` (5 where
        // the manifest says 5, else the package default 6; D-0061 item 1).
        .target(
            name: "״גיך", dependencies: [],
            path: "Sources/ביבליאָטעק/״גיך",
            swiftSettings: [.swiftLanguageMode(.v5)]),
        .target(
            name: "״אָביעקטיװ־צע", dependencies: ["״גיך"],
            path: "Sources/ביבליאָטעק/״אָביעקטיװ־צע"),
        .target(
            name: "״יסוד", dependencies: ["״גיך", "״אָביעקטיװ־צע", "״באַאָבאַכטונג"],
            path: "Sources/ביבליאָטעק/״יסוד",
            swiftSettings: [.swiftLanguageMode(.v5)]),
        .target(
            name: "״באַאָבאַכטונג", dependencies: ["״גיך"],
            path: "Sources/ביבליאָטעק/״באַאָבאַכטונג",
            swiftSettings: [.swiftLanguageMode(.v5)]),
        .target(
            name: "״קערן־גראַפֿיק", dependencies: ["״יסוד"],
            path: "Sources/ביבליאָטעק/״קערן־גראַפֿיק",
            swiftSettings: [.swiftLanguageMode(.v5)]),
        .target(
            name: "״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן", dependencies: ["״יסוד"],
            path: "Sources/ביבליאָטעק/״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן",
            swiftSettings: [.swiftLanguageMode(.v5)]),
        .target(
            name: "״סימבאָלן", dependencies: ["״יסוד"],
            path: "Sources/ביבליאָטעק/״סימבאָלן",
            swiftSettings: [.swiftLanguageMode(.v5)]),
        .target(
            name: "״גיך־ו״י", dependencies: ["״יסוד", "״קערן־גראַפֿיק", "״באַאָבאַכטונג", "״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן", "״סימבאָלן"],
            path: "Sources/ביבליאָטעק/״גיך־ו״י",
            swiftSettings: [.swiftLanguageMode(.v5)]),
        .target(
            name: "״דיאַגראַמען", dependencies: ["״גיך־ו״י"],
            path: "Sources/ביבליאָטעק/״דיאַגראַמען",
            swiftSettings: [.swiftLanguageMode(.v5)]),
        .target(
            name: "״גיך־דאַטן", dependencies: ["״יסוד", "״באַאָבאַכטונג"],
            path: "Sources/ביבליאָטעק/״גיך־דאַטן",
            swiftSettings: [.swiftLanguageMode(.v5)]),
        .target(
            name: "״אַפּ־כּלים", dependencies: ["״יסוד", "״קערן־גראַפֿיק", "״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן"],
            path: "Sources/ביבליאָטעק/״אַפּ־כּלים",
            swiftSettings: [.swiftLanguageMode(.v5)]),
        .target(
            name: "״אַרגומענט־צעגלידערער", dependencies: ["״גיך", .product(name: "ArgumentParser", package: "swift-argument-parser")],
            path: "Sources/ביבליאָטעק/״אַרגומענט־צעגלידערער"),
        .target(
            name: "ביבליאָטעק",
            dependencies: ["״גיך", "״אָביעקטיװ־צע", "״יסוד", "״באַאָבאַכטונג", "״קערן־גראַפֿיק", "״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן", "״סימבאָלן", "״גיך־ו״י", "״דיאַגראַמען", "״גיך־דאַטן", "״אַפּ־כּלים", "״אַרגומענט־צעגלידערער"],
            path: "Sources/ביבליאָטעק/ביבליאָטעק"),
    ]
)
