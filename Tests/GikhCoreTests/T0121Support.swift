// Shared helpers for the task 0121 tests (the follow-ups of the independent review of task 0116,
// evidence/W08/0116-review.md; decisions D-0081, D-0083). Suites are named `T0121_…` so they can be
// run with `swift test --filter '\.T0121_'`.
//
// Rules, as for the locked W08R tests (W08RSupport.swift, whose process and snapshot helpers these
// suites reuse): texts are compared as UTF-8 bytes or scalars; Yiddish in Swift sources is written
// with literal Hebrew letters, except where a test needs exact scalars (then `\u{…}`, said so);
// fixtures are read only from Tests/Fixtures/T0121 and Tests/Fixtures/W08.

import Foundation
import Testing
import GikhCore

enum T0121 {
    /// `Tests/Fixtures/T0121`, located from this file.
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/T0121")
        .standardizedFileURL

    static func fixtureURL(_ relative: String) -> URL {
        fixturesDirectory.appending(path: relative)
    }

    /// Copies the fixture directory `relative` to `destination` (created).
    static func copyFixtureDirectory(_ relative: String, to destination: URL) throws {
        try FileManager.default.createDirectory(
            at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: fixtureURL(relative), to: destination)
    }

    /// The Mode C header every audit text starts with (BC §2).
    static let header = "#sourceLocation(file: \"src/v.gikh\", line: 1)\n"

    /// The UTF-8 column (1-based) of the first `token` on `line` of `text`.
    static func column(of token: String, line: Int, in text: String) throws -> Int {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
        guard line >= 1, line <= lines.count, let range = lines[line - 1].range(of: token) else {
            throw W08RFailure("no \(token) on line \(line)")
        }
        return lines[line - 1][..<range.lowerBound].utf8.count + 1
    }
}

/// One initializer call of a Mode C text and whether the audit must keep its occurrence.
struct T0121InitializerCase: Sendable, CustomTestStringConvertible {
    let label: String
    /// The Mode C text; its first line is the `#sourceLocation` line.
    let text: String
    /// 1-based line of the occurrence.
    let line: Int
    /// The token the occurrence is recorded at: its first occurrence on `line`.
    let at: String
    /// The initializer's name as the index records it.
    let initializer: String
    /// The roles the index records (73764 for a call through a name, 65540 for a call through
    /// type sugar, both measured on Swift 6.4.2).
    let roles: UInt64
    /// True if the occurrence must be kept (the call spells an English label of it).
    let kept: Bool
    var testDescription: String { label }

    static let file = "Sources/App/v.swift"

    func occurrence(usr: String? = nil) throws -> IndexOccurrence {
        IndexOccurrence(
            module: "App", file: Self.file, line: line,
            column: try T0121.column(of: at, line: line, in: text),
            roles: IndexRoles(rawValue: roles), kind: 22, subkind: 0, name: initializer,
            usr: usr ?? "s:7SwiftUI4TypeV\(initializer.utf8.count)fixture", relations: [])
    }

    /// Runs `droppingUnspelledInitializers` on this case alone and checks the decision.
    func check(sourceLocation: Testing.SourceLocation = #_sourceLocation) throws {
        let occurrence = try occurrence()
        let result = AuditReport.droppingUnspelledInitializers([occurrence], modeCTexts: [Self.file: text])
        if kept {
            #expect(
                result == [occurrence], "dropped, but the call spells an English label: \(label)",
                sourceLocation: sourceLocation)
        } else {
            #expect(result.isEmpty, "kept, but the call spells no English label: \(label)", sourceLocation: sourceLocation)
        }
    }

    /// All `cases` in one Mode C file, one after the other: the decision for one call must not
    /// depend on the calls around it (a call's scan must not run into the next statement).
    static func checkInOneFile(_ cases: [T0121InitializerCase], sourceLocation: Testing.SourceLocation = #_sourceLocation)
        throws
    {
        var text = T0121.header
        var occurrences: [IndexOccurrence] = []
        var expected: [IndexOccurrence] = []
        for testCase in cases {
            // Lines already in `text` (it ends in "\n"); the case's line L becomes `offset + L - 1`.
            let offset = text.split(separator: "\n", omittingEmptySubsequences: false).count - 1
            text += String(testCase.text.dropFirst(T0121.header.count))
            let line = testCase.line + offset - 1
            let occurrence = IndexOccurrence(
                module: "App", file: file, line: line, column: try T0121.column(of: testCase.at, line: line, in: text),
                roles: IndexRoles(rawValue: testCase.roles), kind: 22, subkind: 0, name: testCase.initializer,
                usr: "s:fixture\(occurrences.count)", relations: [])
            occurrences.append(occurrence)
            if testCase.kept { expected.append(occurrence) }
        }
        let result = AuditReport.droppingUnspelledInitializers(occurrences, modeCTexts: [file: text])
        let missing = expected.filter { !result.contains($0) }.map { "\($0.name)@\($0.line)" }
        let extra = result.filter { !expected.contains($0) }.map { "\($0.name)@\($0.line)" }
        #expect(missing.isEmpty && extra.isEmpty, "dropped: \(missing); kept: \(extra)", sourceLocation: sourceLocation)
    }
}
