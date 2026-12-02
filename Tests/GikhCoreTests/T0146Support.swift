// Shared helpers for the tests of tasks 0146 and 0155 (D-0120). An original that is emitted into the client (no
// symbol in the framework) and returns an opaque type whose underlying type depends on availability needs its
// opaque type descriptor in every module that uses it, and the compiler emits that descriptor only in a module
// whose own source names the original. A call that arrives through an inlined (`@_transparent`) wrapper leaves
// the reference undefined. The wrappers stay as they are; the generator records such originals in the manifest
// (`anchors:`), and the build adds internal declarations that name them ("anchors") to the app module, in the
// file of the implicit imports. Reports: evidence/W09/0146-diagnosis-report.md (the cause),
// evidence/W09/0146-0155-tests-report.md (the interface these tests pin). Fixtures: Tests/Fixtures/T0146/.
//
// Kit.swiftinterface is swiftc 6.4.2's interface of Kit.swift beside it. The link tests run swiftc and ld through
// xcrun in a new temporary directory; nothing is built inside the fixtures.

import Foundation
import Testing
import GikhCore

enum T0146 {
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/T0146")
        .standardizedFileURL

    static func text(_ relative: String) throws -> String {
        let data = try Data(contentsOf: fixturesDirectory.appending(path: relative))
        guard let text = String(data: data, encoding: .utf8) else { throw W08RFailure("\(relative) is not valid UTF-8") }
        return text
    }

    static let wrapperPath = "\u{05F4}קיט/\u{05F4}קיט.swift"
    /// The module name the wrapper file is compiled under (BG §8: `״` becomes `_`).
    static let wrapperModule = "_קיט"

    static func config() throws -> BibliotekConfig {
        try BibliotekConfig.load(SourceText(text: try text("config.yaml"), file: "config.yaml"))
    }

    /// The generator on the fixture.
    static func generate() throws -> BibliotekGeneration {
        try BibliotekGenerator.generate(
            interfaces: [
                InterfaceText(module: "Kit", source: SourceText(text: try text("Kit.swiftinterface"), file: "Kit.swiftinterface"))
            ],
            config: try config(),
            selection: try BibliotekSelection.load(SourceText(text: try text("selection.yaml"), file: "selection.yaml")),
            lexicon: try Lexicon.load(
                canonical: SourceText(text: try text("lexicon/canonical.yaml"), file: "canonical.yaml"),
                suggested: SourceText(text: try text("lexicon/suggested.yaml"), file: "suggested.yaml"),
                candidates: SourceText(text: try text("lexicon/candidates.yaml"), file: "candidates.yaml")),
            sdkVersion: "fixture")
    }

    /// The generated wrapper file of the fixture.
    static func wrapper() throws -> String {
        let generation = try generate()
        guard let file = generation.files.first(where: { $0.path == wrapperPath }) else {
            throw W08RFailure("the generator wrote no \(wrapperPath): \(generation.files.map(\.path))")
        }
        return file.text
    }

    /// The `extension … { … }` blocks of a generated file (separated by empty lines) that contain `marker`.
    static func blocks(of text: String, containing marker: String) -> [String] {
        text.components(separatedBy: "\n\n").map { $0.trimmingCharacters(in: .newlines) }.filter { $0.contains(marker) }
    }

    static let xcrun = URL(filePath: "/usr/bin/xcrun")

    /// Runs a tool through xcrun in `directory` and expects it to succeed.
    @discardableResult
    static func tool(
        _ arguments: [String], in directory: URL, _ what: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> W08R.ProcessResult {
        let result = try W08R.run(xcrun, arguments, in: directory)
        if result.status != 0 {
            Issue.record("\(what) failed: xcrun \(arguments.joined(separator: " "))\n\(demangled(result.standardError))", sourceLocation: sourceLocation)
            throw W08RFailure("\(what) failed")
        }
        return result
    }

    /// Linker output with its Swift symbols demangled (best effort).
    static func demangled(_ text: String) -> String {
        guard let scratch = try? W08R.temporaryDirectory("t0146-demangle") else { return text }
        defer { try? FileManager.default.removeItem(at: scratch) }
        let symbols = text.split(whereSeparator: { " \t\n\",".contains($0) }).map(String.init)
            .filter { $0.hasPrefix("_$s") || $0.hasPrefix("$s") }
        var out = text
        for symbol in Set(symbols) {
            if let r = try? W08R.run(xcrun, ["swift-demangle", "--compact", symbol], in: scratch), r.status == 0 {
                out = out.replacingOccurrences(of: symbol, with: r.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines))
            }
        }
        return out
    }

    /// Runs the built `gikh` in `directory`.
    static func gikh(_ arguments: [String], in directory: URL) throws -> W08R.ProcessResult {
        try W08R.run(try W08R.gikhExecutable(), arguments, in: directory)
    }

    /// `gikh implicit-imports <arguments>` writing `name` in `directory`; the file's text. Records an issue and
    /// throws when the command fails or prints anything.
    static func implicitImports(
        _ arguments: [String], output name: String = "_GikhImplicitImports.swift", in directory: URL,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> String {
        let result = try gikh(["implicit-imports"] + arguments, in: directory)
        guard result.status == 0, result.standardOutput.isEmpty, result.standardError.isEmpty else {
            Issue.record("gikh implicit-imports \(arguments.joined(separator: " ")): \(result)", sourceLocation: sourceLocation)
            throw W08RFailure("gikh implicit-imports failed")
        }
        return String(decoding: try Data(contentsOf: directory.appending(path: name)), as: UTF8.self)
    }

    /// The path of a fixture file.
    static func path(_ relative: String) -> String { fixturesDirectory.appending(path: relative).path }

    /// The repository's root (for bibliotek/manifest.yaml).
    static let root: URL = fixturesDirectory.appending(path: "../../..").standardizedFileURL

    /// The `anchors:` section of a manifest text: from that line to the end, or "" when there is none.
    static func anchorsSection(of manifest: String) -> String {
        guard let range = manifest.range(of: "\nanchors:\n") else { return "" }
        return String(manifest[manifest.index(after: range.lowerBound)...])
    }

    /// The directory of the build's products (where `gikh` is): the wrapper modules and the library are there.
    static func productsDirectory() throws -> URL {
        try W08R.gikhExecutable().deletingLastPathComponent()
    }
}
