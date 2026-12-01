// Task 0130 (D-0103): `gikh audit --compiled` refuses an index store that has no unit for a Mode C
// file under `--compiled`, as `gikh scan` does for a source file (T0130_5). The audit finds its
// Mode C files through the index today, so a Mode C file without a unit is simply not audited
// and the report says nothing about it.
//
// Setup, as T0121_3: T/proj/src/*.swift are Mode C files (first line `#sourceLocation(file:
// "src/<name>.gikh", line: 1)`), T/proj/build/store their index store, a configuration with no
// group, the W08 audit fixture's manifest and dictionary 5.
//
// Pinned: two Mode C files indexed by one `swiftc -typecheck` (one unit, the last file's): exit 2,
// nothing on standard output, standard error starts with `gikh: `, has the word `incomplete` and names the Mode C file that
// has no unit. With a unit per file the audit runs (exit 1: the fixture has uncovered rows) and
// lists a row first used in each file.
// Not pinned: a `.swift` file under `--compiled` that is not Mode C (no `#sourceLocation` line).

import Foundation
import Testing
import GikhCore

@Suite struct T0130_6_AuditIncompleteStore {

    static let first = """
        #sourceLocation(file: "src/a.gikh", line: 1)
        func a() -> [Int] {
            return [Int](repeating: 1, count: 2)
        }

        """

    static let second = """
        #sourceLocation(file: "src/b.gikh", line: 1)
        func b() -> [String: Int] {
            return [String: Int](minimumCapacity: 2)
        }

        """

    static func audit(unitPerFile: Bool) throws -> W08R.ProcessResult {
        let t = try W08R.temporaryDirectory("t0130-audit")
        defer { try? FileManager.default.removeItem(at: t) }
        let src = t.appending(path: "proj/src")
        try W08R.write(first, to: src.appending(path: "a.swift"))
        try W08R.write(second, to: src.appending(path: "b.swift"))
        try W08R.write(T0130_5_ScanIncompleteStore.config, to: t.appending(path: "config.yaml"))
        let build = t.appending(path: "proj/build")
        try FileManager.default.createDirectory(at: build.appending(path: "objects"), withIntermediateDirectories: true)
        let common = ["-parse-as-library", "-module-name", "App", "-index-store-path", build.appending(path: "store").path]
        let index =
            unitPerFile
            ? try W08R.xcrun(
                ["swiftc", "-c"] + common + [src.appending(path: "a.swift").path, src.appending(path: "b.swift").path],
                in: build.appending(path: "objects"))
            : try W08R.xcrun(["swiftc", "-typecheck"] + common + ["./a.swift", "./b.swift"], in: src)
        guard index.status == 0 else { throw W08RFailure("swiftc failed: \(index)") }
        return try W08R.gikh(
            [
                "audit", "--compiled", "proj", "--project", "proj", "--config", "config.yaml",
                "--manifest", W08.fixtureURL("audit/manifest.yaml").path,
                "--macros", W08.fixtureURL("audit/macros-and-selectors.yaml").path,
                "--cache", t.appending(path: "cache").path,
            ], in: t)
    }

    /// Fails at the head: exit 1 and a report about `src/b.gikh` alone.
    @Test func aStoreWithoutAUnitForAModeCFileIsRefused() throws {
        let result = try Self.audit(unitPerFile: false)
        #expect(result.status == 2, "\(result)")
        #expect(result.standardOutput.isEmpty, "\(result)")
        #expect(result.standardError.hasPrefix("gikh: "), "\(result)")
        #expect(result.standardError.contains("incomplete"), "the message does not say «incomplete»:\n\(result)")
        #expect(result.standardError.contains("src/a.swift"), "the message does not name src/a.swift:\n\(result)")
    }

    /// Control (passes at the head).
    @Test func withAUnitPerModeCFileTheAuditRunsOverBoth() throws {
        let result = try Self.audit(unitPerFile: true)
        #expect(result.status == 1, "\(result)")
        #expect(result.standardOutput.contains("init(repeating:count:)") && result.standardOutput.contains("src/a.gikh:2"), "\(result)")
        #expect(result.standardOutput.contains("init(minimumCapacity:)") && result.standardOutput.contains("src/b.gikh:2"), "\(result)")
    }
}
