// Task 0116, F2 (D-0072 item 3): `gikh audit` that finds no Mode C file under `--compiled` exits 2
// with a message on standard error. "0 symbols" over nothing is not a pass.
//
// The reviewer's two cases (evidence/W08/review.md F2): the Mode C file lies outside `--compiled`
// because `--compiled` names the build directory (`.build`) or the index store root itself; its
// path then stays absolute and the W08 code skips it. A third case: every file inside
// `--compiled` is plain Swift (no `#sourceLocation` first line), as when Mode A is audited.
//
// Setup, per test, in a new temporary directory T:
//   T/proj/src/v.swift      Mode C: `#sourceLocation(file: "src/v.gikh", line: 1)`, then `print`
//   T/proj/build/store      its index store (`xcrun swiftc -index-file`, as W06Support does)
//   T/config.yaml           a configuration with no group (so nothing is extracted)
// and the W08 audit fixture's manifest and dictionary 5. With an empty symbol table `print` is
// unresolved, so a real audit of this build has one `uncovered` row and exits 1 (the control).

import Foundation
import Testing
import GikhCore

@Suite struct W08R_2_AuditNoModeC {

    static let modeC = "#sourceLocation(file: \"src/v.gikh\", line: 1)\nfunc f() {\n    print(\"x\")\n}\n"
    static let modeA = "func f() {\n    print(\"x\")\n}\n"
    static let config =
        "format: 1\ndeploymentTarget: \"27.0\"\numbrella: ביבליאטעק\ngroups: []\ninterfaces: []\nfallbackTasks: []\n"

    /// T with `proj/src/v.swift` holding `source`, indexed into `proj/build/store`.
    static func build(_ source: String) throws -> URL {
        let t = try W08R.temporaryDirectory("audit")
        let src = t.appending(path: "proj/src")
        try W08R.write(source, to: src.appending(path: "v.swift"))
        try W08R.write(config, to: t.appending(path: "config.yaml"))
        let result = try W08R.xcrun(
            [
                "swiftc", "-index-file", "-index-file-path", "v.swift", "v.swift", "-parse-as-library",
                "-module-name", "App", "-index-store-path", "../build/store", "-o", "/dev/null",
            ], in: src)
        guard result.status == 0 else { throw W08RFailure("swiftc -index-file failed: \(result)") }
        return t
    }

    static func audit(_ compiled: String, in t: URL) throws -> W08R.ProcessResult {
        try W08R.gikh(
            [
                "audit", "--compiled", compiled, "--project", "proj", "--config", "config.yaml",
                "--manifest", W08.fixtureURL("audit/manifest.yaml").path,
                "--macros", W08.fixtureURL("audit/macros-and-selectors.yaml").path,
                "--cache", t.appending(path: "cache").path,
            ], in: t)
    }

    static func expectNoModeCFailure(_ result: W08R.ProcessResult, _ context: String) {
        #expect(result.status == 2, "\(context): \(result)")
        #expect(result.standardOutput.isEmpty, "\(context): a report was printed: \(result)")
        #expect(result.standardError.hasPrefix("gikh: "), "\(context): \(result)")
        #expect(result.standardError.contains("Mode C"), "\(context): the message does not say what is missing: \(result)")
    }

    @Test func theControlFindsTheModeCFileAndReportsItsRow() throws {
        let t = try Self.build(Self.modeC)
        defer { try? FileManager.default.removeItem(at: t) }
        let result = try Self.audit("proj", in: t)
        #expect(result.status == 1, "\(result)")
        #expect(result.standardOutput.hasPrefix("gikh audit: proj: 1 symbols used in English in Mode C"), "\(result)")
        #expect(result.standardOutput.contains("src/v.gikh:2"), "\(result)")
    }

    @Test func compiledNamingTheBuildDirectoryWithTheModeCFileOutsideExits2() throws {
        let t = try Self.build(Self.modeC)
        defer { try? FileManager.default.removeItem(at: t) }
        Self.expectNoModeCFailure(try Self.audit("proj/build", in: t), "--compiled proj/build")
    }

    @Test func compiledNamingTheStoreRootExits2() throws {
        let t = try Self.build(Self.modeC)
        defer { try? FileManager.default.removeItem(at: t) }
        Self.expectNoModeCFailure(try Self.audit("proj/build/store", in: t), "--compiled proj/build/store")
    }

    @Test func aBuildOfPlainSwiftWithNoModeCFileExits2() throws {
        let t = try Self.build(Self.modeA)
        defer { try? FileManager.default.removeItem(at: t) }
        Self.expectNoModeCFailure(try Self.audit("proj", in: t), "--compiled proj (Mode A only)")
    }
}
