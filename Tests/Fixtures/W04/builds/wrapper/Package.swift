// swift-tools-version: 6.4
import PackageDescription

// W04 build fixtures: two wrapper modules standing in for ביבליאטעק until W07
// (docs/b-to-c.md §9.4). Renames only: @_exported import, typealiases, @_transparent forwarders.
// The targets are named with ״ and ־; SwiftPM and Xcode compile them as _פרוב_יסוד and
// _פרוב_בליקן (D-0022).
let package = Package(
    name: "wrapper",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "״פרוב־יסוד", targets: ["״פרוב־יסוד"]),
        .library(name: "״פרוב־בליקן", targets: ["״פרוב־בליקן"]),
    ],
    targets: [
        .target(name: "״פרוב־יסוד"),
        .target(name: "״פרוב־בליקן"),
    ]
)
