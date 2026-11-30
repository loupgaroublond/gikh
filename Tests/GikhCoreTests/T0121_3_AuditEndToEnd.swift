// Task 0121, R1 and R2 through the real tool chain: a Mode C file indexed by
// `xcrun swiftc -index-file` and audited by the `gikh` executable of this build, as W08R_2 does,
// so the occurrences are the compiler's own (positions, roles 73764 and 65540), not made up.
//
// Setup, per test, in a new temporary directory T:
//   T/proj/src/v.swift      Mode C (`#sourceLocation(file: "src/v.gikh", line: 1)`)
//   T/proj/build/store      its index store
//   T/config.yaml           a configuration with no group (every use is a row)
// and the W08 audit fixture's manifest and dictionary 5.
//
// The rows that must appear: `init(action:label:)` (a `Button` whose first trailing closure is on
// the next line, then `label:`, R1), `init(repeating:count:)` and `init(uniqueKeysWithValues:)`
// (calls through `[Int]` and `[String: Int]`, R2). The row that must not: the next-line `HStack`'s
// `init(alignment:spacing:content:)` (no label spelled). The row FIRST column is checked, so a row
// that comes from another call cannot stand in.

import Foundation
import Testing
import GikhCore

@Suite struct T0121_3_AuditEndToEnd {

    // Mode C line L is .gikh line L − 1.
    static let modeC = """
        #sourceLocation(file: "src/v.gikh", line: 1)
        import SwiftUI
        func f() {
            let v = Button
            { print("a") }
            label: { Text("x") }
            let n = HStack
            {
                Text("c")
            }
            let a = [Int](repeating: 1, count: 2)
            let b = [String: Int](uniqueKeysWithValues: [])
            print(v, n, a, b)
        }

        """

    static let config =
        "format: 1\ndeploymentTarget: \"27.0\"\numbrella: ביבליאטעק\ngroups: []\ninterfaces: []\nfallbackTasks: []\n"

    static func buildAndAudit() throws -> W08R.ProcessResult {
        let t = try W08R.temporaryDirectory("t0121-audit")
        defer { try? FileManager.default.removeItem(at: t) }
        let src = t.appending(path: "proj/src")
        try W08R.write(modeC, to: src.appending(path: "v.swift"))
        try W08R.write(config, to: t.appending(path: "config.yaml"))
        let index = try W08R.xcrun(
            [
                "swiftc", "-index-file", "-index-file-path", "v.swift", "v.swift", "-parse-as-library",
                "-module-name", "App", "-index-store-path", "../build/store", "-o", "/dev/null",
            ], in: src)
        guard index.status == 0 else { throw W08RFailure("swiftc -index-file failed: \(index)") }
        return try W08R.gikh(
            [
                "audit", "--compiled", "proj", "--project", "proj", "--config", "config.yaml",
                "--manifest", W08.fixtureURL("audit/manifest.yaml").path,
                "--macros", W08.fixtureURL("audit/macros-and-selectors.yaml").path,
                "--cache", t.appending(path: "cache").path,
            ], in: t)
    }

    /// The report's rows (lines after the summary), each split into its columns.
    static func rows(_ output: String) -> [[String]] {
        output.split(separator: "\n").dropFirst().map { $0.split(separator: " ").map(String.init) }
    }

    static func row(_ rows: [[String]], signature: String) -> [String]? {
        rows.first { $0.contains(signature) && $0.contains("init") }
    }

    @Test func theNextLineClosureAndTheSugaredCallsKeepTheirRowsAndTheUnlabelledCallDoesNot() throws {
        let result = try Self.buildAndAudit()
        #expect(result.status == 1, "\(result)")
        #expect(result.standardOutput.hasPrefix("gikh audit: proj: "), "\(result)")
        let rows = Self.rows(result.standardOutput)
        for (signature, first) in [
            ("init(action:label:)", "src/v.gikh:3"),
            ("init(repeating:count:)", "src/v.gikh:10"),
            ("init(uniqueKeysWithValues:)", "src/v.gikh:11"),
        ] {
            if let row = Self.row(rows, signature: signature) {
                #expect(row.contains(first), "\(signature): FIRST is not \(first): \(row)")
            } else {
                Issue.record("no \(signature) row, but the call spells an English label:\n\(result)")
            }
        }
        #expect(
            Self.row(rows, signature: "init(alignment:spacing:content:)") == nil,
            "the next-line HStack spells no label, yet has a row:\n\(result)")
    }
}
