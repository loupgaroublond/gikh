// Shared helpers for the task 0116 tests (the follow-ups of the independent W08 review,
// evidence/W08/review.md; decisions D-0072, D-0064 item 4, D-0068 item 7, D-0069 item 4).
// Suites are named `W08R_…` so they can be run with `swift test --filter '\.W08R_'`.
//
// Rules, as for the locked W08 tests (W08Support.swift):
//  * Texts are compared as UTF-8 bytes (`expectTextBytes`), never with `String ==`.
//  * Yiddish in Swift sources is written with literal Hebrew letters; the maqaf is `\u{05BE}`.
//  * Fixtures are read only from Tests/Fixtures/W08R and Tests/Fixtures/W08, never the real
//    lexicon/ or bibliotek/.
//
// Two suites (W08R_2, W08R_3) test what only the command line does (an exit status, files left
// byte-identical). They run the `gikh` executable that the same build produced (the products
// directory that holds the test bundle), each in a new temporary directory, and W08R_2 builds a
// one-file index store with `xcrun swiftc -index-file` (as W06Support.buildIndex does).

import Foundation
import Testing
import GikhCore

struct W08RFailure: Error, CustomStringConvertible {
    var description: String
    init(_ description: String) { self.description = description }
}

/// A class only so that `Bundle(for:)` finds the test bundle.
private final class W08RBundleMarker {}

enum W08R {
    /// `Tests/Fixtures/W08R`, located from this file.
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/W08R")
        .standardizedFileURL

    static func fixtureURL(_ relative: String) -> URL {
        fixturesDirectory.appending(path: relative)
    }

    /// A fixture file read as UTF-8, byte for byte.
    static func text(_ relative: String) throws -> String {
        let data = try Data(contentsOf: fixtureURL(relative))
        guard let text = String(validating: data, as: UTF8.self) else {
            throw W08RFailure("fixture \(relative) is not valid UTF-8")
        }
        return text
    }

    /// Exact scalar equality (never canonical equivalence).
    static func sameScalars(_ a: String, _ b: String) -> Bool {
        a.unicodeScalars.elementsEqual(b.unicodeScalars)
    }

    static func source(_ relative: String) throws -> SourceText {
        SourceText(text: try text(relative), file: fixtureURL(relative).lastPathComponent)
    }

    /// Every `*.symbols.json` of `<directory>/symbolgraphs`, sorted by file name (scalars).
    static func graphTable(_ directory: String) throws -> SymbolGraphTable {
        let names = try FileManager.default.contentsOfDirectory(atPath: fixtureURL("\(directory)/symbolgraphs").path)
            .filter { $0.hasSuffix(".symbols.json") }
        let sources = try W08.sortedByScalars(names).map { try source("\(directory)/symbolgraphs/\($0)") }
        return try SymbolGraphTable(graphs: sources)
    }

    static func config(_ relative: String) throws -> BibliotekConfig {
        try BibliotekConfig.load(try source(relative))
    }

    // MARK: Temporary directories and file snapshots

    /// A new empty temporary directory, symbolic links resolved.
    static func temporaryDirectory(_ label: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "gikh-w08r-\(label)-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url.resolvingSymlinksInPath().standardizedFileURL
    }

    static func write(_ text: String, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
    }

    /// Copies the fixture directory `relative` to `destination` (created).
    static func copyFixtureDirectory(_ relative: String, to destination: URL) throws {
        try FileManager.default.createDirectory(
            at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: fixtureURL(relative), to: destination)
    }

    /// Every regular file under `root` (relative path → bytes), symbolic links not followed.
    static func snapshot(_ root: URL) throws -> [String: Data] {
        var result: [String: Data] = [:]
        guard let enumerator = FileManager.default.enumerator(
            at: root, includingPropertiesForKeys: [.isRegularFileKey], options: [])
        else { throw W08RFailure("cannot list \(root.path)") }
        let prefix = root.path.hasSuffix("/") ? root.path : root.path + "/"
        for case let url as URL in enumerator {
            let values = try url.resourceValues(forKeys: [.isRegularFileKey])
            guard values.isRegularFile == true else { continue }
            let path = url.resolvingSymlinksInPath().standardizedFileURL.path
            let relative = path.hasPrefix(prefix) ? String(path.dropFirst(prefix.count)) : path
            result[relative] = try Data(contentsOf: url)
        }
        return result
    }

    /// Records an issue for every file added, removed or changed between two snapshots.
    static func expectSameFiles(
        _ before: [String: Data], _ after: [String: Data], _ context: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        for (path, data) in before.sorted(by: { $0.key < $1.key }) {
            if let now = after[path] {
                if now != data { Issue.record("\(context): \(path) changed", sourceLocation: sourceLocation) }
            } else {
                Issue.record("\(context): \(path) was removed", sourceLocation: sourceLocation)
            }
        }
        for path in after.keys.sorted() where before[path] == nil {
            Issue.record("\(context): \(path) was created", sourceLocation: sourceLocation)
        }
    }

    // MARK: Running processes

    struct ProcessResult: CustomStringConvertible {
        var status: Int32
        var standardOutput: String
        var standardError: String
        var description: String {
            "exit \(status)\n--- stdout\n\(standardOutput)--- stderr\n\(standardError)"
        }
    }

    /// Runs `executable` with `arguments` in `directory`; output and error go to files there
    /// (named with a UUID, so a snapshot taken before must leave out `.w08r-*` files).
    static func run(_ executable: URL, _ arguments: [String], in directory: URL) throws -> ProcessResult {
        let scratch = try temporaryDirectory("out")
        defer { try? FileManager.default.removeItem(at: scratch) }
        let outURL = scratch.appending(path: "stdout")
        let errURL = scratch.appending(path: "stderr")
        guard FileManager.default.createFile(atPath: outURL.path, contents: nil),
            FileManager.default.createFile(atPath: errURL.path, contents: nil)
        else { throw W08RFailure("cannot create output files in \(scratch.path)") }
        let out = try FileHandle(forWritingTo: outURL)
        let err = try FileHandle(forWritingTo: errURL)
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.currentDirectoryURL = directory
        var environment = ProcessInfo.processInfo.environment
        environment["NO_COLOR"] = "1"
        process.environment = environment
        process.standardOutput = out
        process.standardError = err
        try process.run()
        process.waitUntilExit()
        try out.close()
        try err.close()
        return ProcessResult(
            status: process.terminationStatus,
            standardOutput: String(decoding: try Data(contentsOf: outURL), as: UTF8.self),
            standardError: String(decoding: try Data(contentsOf: errURL), as: UTF8.self))
    }

    /// The `gikh` executable of this build: in the products directory that holds the test bundle
    /// (`.build/<triple>/debug/gikh` beside `gikhPackageTests.xctest`).
    static func gikhExecutable() throws -> URL {
        let bundle = Bundle(for: W08RBundleMarker.self).bundleURL
        var candidates = [bundle.deletingLastPathComponent().appending(path: "gikh")]
        // A bundle loaded from inside its Contents directory.
        candidates.append(
            bundle.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
                .appending(path: "gikh"))
        for candidate in candidates where FileManager.default.isExecutableFile(atPath: candidate.path) {
            return candidate
        }
        throw W08RFailure(
            "no gikh executable beside the test bundle \(bundle.path); build it with "
                + "`swift build --build-tests` before running these tests")
    }

    static func gikh(_ arguments: [String], in directory: URL) throws -> ProcessResult {
        try run(try gikhExecutable(), arguments, in: directory)
    }

    static func xcrun(_ arguments: [String], in directory: URL) throws -> ProcessResult {
        try run(URL(filePath: "/usr/bin/xcrun"), arguments, in: directory)
    }
}
