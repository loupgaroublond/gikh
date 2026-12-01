// Shared helpers for the tests of tasks 0138, 0139 and 0140 (the apps' last Mode C compile errors after the
// generator round of tasks 0110 and 0125; report: evidence/W07/gen2-tests-report.md): runs of the generator on
// the small fixtures under Tests/Fixtures/T0138/ and Tests/Fixtures/T0139/. Rules as in W07Support.swift
// (scalars and bytes, `\u{...}` with braces only, no swift-syntax, no subprocess, fixtures only). The fixture
// interfaces are written by hand in the form swiftc 6.4.2 prints; every Yiddish word is a placeholder.

import Foundation
import Testing
import GikhCore

struct GenFixtureFailure: Error, CustomStringConvertible {
    var description: String
    init(_ description: String) { self.description = description }
}

/// One generator fixture area: `Tests/Fixtures/<area>/<directory>/{config.yaml, selection.yaml, *.swiftinterface}`
/// with the lexicon in `Tests/Fixtures/<area>/lexicon/`.
struct GenFixture {
    let area: String

    static let t0138 = GenFixture(area: "T0138")
    static let t0139 = GenFixture(area: "T0139")
    static let t0140 = GenFixture(area: "T0140")

    var directory: URL {
        URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../Fixtures/\(area)").standardizedFileURL
    }

    func text(_ relative: String) throws -> String {
        let data = try Data(contentsOf: directory.appending(path: relative))
        guard let text = String(data: data, encoding: .utf8) else {
            throw GenFixtureFailure("Tests/Fixtures/\(area)/\(relative) is not valid UTF-8")
        }
        return text
    }

    func lexicon() throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: try text("lexicon/canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try text("lexicon/suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try text("lexicon/candidates.yaml"), file: "candidates.yaml"))
    }

    func config(_ fixture: String) throws -> BibliotekConfig {
        try BibliotekConfig.load(SourceText(text: try text("\(fixture)/config.yaml"), file: "config.yaml"))
    }

    /// The generator on one fixture directory, its interfaces as the configuration names them.
    func generate(_ fixture: String, selection: String = "selection.yaml") throws -> BibliotekGeneration {
        let config = try config(fixture)
        let interfaces = try config.interfaces.map { location -> InterfaceText in
            guard case .file(let path) = location.source else {
                throw GenFixtureFailure("\(area)/\(fixture): only file: interfaces are used by the fixtures")
            }
            return InterfaceText(
                module: location.module, source: SourceText(text: try text("\(fixture)/\(path)"), file: path))
        }
        return try BibliotekGenerator.generate(
            interfaces: interfaces, config: config,
            selection: try BibliotekSelection.load(SourceText(text: try text("\(fixture)/\(selection)"), file: selection)),
            lexicon: try lexicon(), sdkVersion: "fixture")
    }

    // MARK: Reading the result

    /// `namespace english -> yiddish kind`, one per manifest entry, in manifest order.
    static func entryRows(_ manifest: BibliotekManifest, namespace: String? = nil) -> [String] {
        manifest.entries.filter { namespace == nil || scalars($0.namespace.path) == scalars(namespace!) }.map {
            "\($0.namespace.path) \($0.english.text) -> \(fp($0.yiddish.text)) \($0.kind.rawValue)"
        }
    }

    static func entryRow(_ namespace: String, _ english: String, _ yiddish: String, _ kind: String) -> String {
        "\(namespace) \(english) -> \(fp(yiddish)) \(kind)"
    }

    /// `namespace english reason`, one per unwrapped symbol, in manifest order.
    static func unwrappedRows(_ manifest: BibliotekManifest) -> [String] {
        manifest.unwrapped.map { "\($0.namespace.path) \($0.english.text) \($0.reason.rawValue)" }
    }

    /// The generated file whose text has `marker`, or a failure naming the files.
    static func file(_ generation: BibliotekGeneration, containing marker: String) throws -> GeneratedFile {
        guard let file = generation.files.first(where: { W07Review.count(marker, in: $0.text) > 0 }) else {
            throw GenFixtureFailure("no generated file contains \(fp(marker)); files: \(generation.files.map(\.path))")
        }
        return file
    }

    /// The declaration blocks (W07Review.declarationBlocks) of every generated file that contain `marker`,
    /// with `@_disfavoredOverload` removed when `withoutDisfavored`.
    static func blocks(_ generation: BibliotekGeneration, containing marker: String, withoutDisfavored: Bool = true)
        -> [String]
    {
        generation.files.flatMap { W07Review.declarationBlocks($0.text) }
            .filter { W07Review.count(marker, in: W07Review.withoutDisfavored($0)) > 0 }
            .map { withoutDisfavored ? W07Review.withoutDisfavored($0) : $0 }
    }
}
