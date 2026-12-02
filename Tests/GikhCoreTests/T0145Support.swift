// Shared helpers for the task 0145 tests (D-0116): `gikh to-hybrid` without `--target-facts`
// computes the facts of its `.gikh` inputs itself. Report: evidence/W09/0145-tests-report.md.
//
// Everything goes through the `gikh` executable of this build (found as the W08R suites find it),
// with the compiled dictionaries. Fixtures: Tests/Fixtures/T0145/. `target/` (three files, one in
// a subdirectory) and `meaning/gikh/` are `gikh to-yiddish` of English programs at 5a676ba3; words
// the lexicon lacks stay English there, which does not matter here. The fixtures are copied to a
// new temporary directory for every test; all conversions that are compared read the same copy,
// because Mode C and the source map hold the input's path.

import Foundation
import Testing

enum T0145 {
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/T0145")
        .standardizedFileURL

    /// The option that turns the computing of the facts off.
    static let optOut = "--no-target-facts"

    /// A new temporary directory holding a copy of Tests/Fixtures/T0145 as `f`.
    struct Work {
        var root: URL
        var fixtures: URL { root.appending(path: "f") }
        var target: URL { fixtures.appending(path: "target") }
        func remove() { try? FileManager.default.removeItem(at: root) }
    }

    static func work() throws -> Work {
        let root = try W08R.temporaryDirectory("t0145")
        let work = Work(root: root)
        try FileManager.default.copyItem(at: fixturesDirectory, to: work.fixtures)
        return work
    }

    /// Runs `gikh` in the work directory and expects the exit status.
    @discardableResult
    static func gikh(
        _ arguments: [String], in work: Work, expecting status: Int32 = 0,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> W08R.ProcessResult {
        let result = try W08R.run(try W08R.gikhExecutable(), arguments, in: work.root)
        #expect(result.status == status, "gikh \(arguments.joined(separator: " ")): \(result)", sourceLocation: sourceLocation)
        return result
    }

    /// Every file under `directory`, by its relative path.
    static func files(_ directory: URL) throws -> [String: Data] {
        var result: [String: Data] = [:]
        let base = directory.resolvingSymlinksInPath().standardizedFileURL.path
        guard let enumerator = FileManager.default.enumerator(atPath: base) else { return [:] }
        while let relative = enumerator.nextObject() as? String {
            let url = URL(filePath: base).appending(path: relative)
            var isDirectory: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), !isDirectory.boolValue else { continue }
            result[relative] = try Data(contentsOf: url)
        }
        return result
    }

    /// Expects the two directories to hold the same files with the same bytes, and at least
    /// `count` files.
    static func expectSameFiles(
        _ got: URL, _ expected: URL, count: Int, _ context: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let a = try files(got)
        let b = try files(expected)
        #expect(b.count == count, "\(context): \(b.keys.sorted()) expected \(count) files", sourceLocation: sourceLocation)
        #expect(a.keys.sorted() == b.keys.sorted(), "\(context): the file names differ", sourceLocation: sourceLocation)
        for (path, data) in b.sorted(by: { $0.key < $1.key }) where a[path] != nil && a[path] != data {
            Issue.record("\(context): \(path) differs", sourceLocation: sourceLocation)
        }
    }

    /// The lines of a Mode C file after its `#sourceLocation` line.
    static func code(_ url: URL) throws -> [String] {
        let text = String(decoding: try Data(contentsOf: url), as: UTF8.self)
        return text.split(separator: "\n", omittingEmptySubsequences: false).dropFirst().map(String.init)
    }

    /// True if some line of `lines` contains `part`, compared by UTF-8 bytes.
    static func has(_ lines: [String], _ part: String) -> Bool {
        let needle = Array(part.utf8)
        return lines.contains { line in
            let bytes = Array(line.utf8)
            guard bytes.count >= needle.count else { return false }
            return (0...(bytes.count - needle.count)).contains { Array(bytes[$0..<($0 + needle.count)]) == needle }
        }
    }

    /// `gikh target-facts <inputs> -o <facts>` then `gikh to-hybrid <inputs> -o <output>
    /// --target-facts <facts>`: what the default must equal.
    static func twoSteps(_ inputs: [String], into output: String, in work: Work, extra: [String] = []) throws {
        let facts = work.root.appending(path: "facts-\(UUID().uuidString).txt").path
        try gikh(["target-facts"] + inputs + ["-o", facts], in: work)
        try gikh(["to-hybrid"] + inputs + ["-o", output, "--target-facts", facts] + extra, in: work)
    }
}
