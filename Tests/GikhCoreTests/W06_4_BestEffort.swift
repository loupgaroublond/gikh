// W06.4: B→A of a project that does not build is best effort, with a warning at every ambiguous
// spot. Plan: docs/w06-test-plan.md section 5.1 (the script check W06.4.sh is separate).
// Steps 1 and 3 run `xcrun swiftc` (a few seconds each; no network, no GUI).

import Foundation
import Testing
import GikhCore

@Suite struct W06_4_BestEffort {

    static let staleIndexWarning =
        "main.gikh:1:1: warning: the index has no up-to-date Mode C for this file; names are resolved by the dictionaries only"

    static func brokenModeB() throws -> String { try W06.modeB("broken/main.gikh") }

    // 1. It does not build.
    @Test func theBrokenProjectDoesNotTypecheck() throws {
        let t = try W06.temporaryDirectory("typecheck")
        _ = try W06.writeModeC(try Self.brokenModeB(), into: t)
        let main = t.appending(path: "main.swift").path
        let prelude = t.appending(path: "prelude.swift").path
        let result = try W06.xcrun(
            [
                "swiftc", "-typecheck", main, prelude, "-parse-as-library", "-swift-version", "6", "-module-name",
                W06.storeModule,
            ], in: t)
        #expect(result.status != 0, "swiftc -typecheck succeeded on the broken project")
        #expect(
            W06.contains(result.standardError, "/fixtures/W06/store/main.gikh:22:"),
            "standard error: \(result.standardError)")
    }

    // 2. No index.
    @Test func withNoIndexEveryAmbiguousCallGetsTheFirstCandidateAndAWarning() throws {
        let a = try BToA.transpile(
            try Self.brokenModeB(), gikhPath: W06.storeGikhPath, module: W06.storeModule,
            dictionaries: try W06.dictionaries(project: try W06.storeEntries()), index: nil)
        W06.expectBytes(a.text, try W06.rawText("broken/main.swift.expected"), "B→A with no index")
        W06.expectLines(
            W06.warningLines(a.warnings, file: "main.gikh"), W06.storeAmbiguityWarnings, "B→A with no index: warnings")
    }

    // 3. A stale index: the index of the good text, used for the broken one.
    @Test func withAStaleIndexTheIndexIsNotUsedAndThatIsReported() throws {
        let built = try W06.buildIndex(try W06.modeB("store/main.gikh.expected"))
        #expect(built.compile.status == 0, "swiftc: \(built.compile.standardError)")
        #expect(built.modeCFiles.count == 1, "the good text's index has one Mode C file for the gikhPath")
        let a = try BToA.transpile(
            try Self.brokenModeB(), gikhPath: W06.storeGikhPath, module: W06.storeModule,
            dictionaries: try W06.dictionaries(project: try W06.storeEntries()), index: built.index)
        W06.expectBytes(a.text, try W06.rawText("broken/main.swift.expected"), "B→A with a stale index")
        W06.expectLines(
            W06.warningLines(a.warnings, file: "main.gikh"), [Self.staleIndexWarning] + W06.storeAmbiguityWarnings,
            "B→A with a stale index: warnings")
    }

    // 4. A syntax error: line 21 cut right after `.מאפע {`.
    @Test func aSyntaxErrorDoesNotStopBToA() throws {
        let good = try W06.modeB("store/main.gikh.expected")
        var lines = W06.lines(good)
        #expect(lines.count == 22, "store/main.gikh.expected has 21 lines and a final line end")
        let cut = ".מאפע {"
        let offset = try #require(W06.scalarOffset(of: cut, in: lines[20]), "line 21 has .מאפע {")
        let kept = Array(lines[20].unicodeScalars)[0..<(offset + cut.unicodeScalars.count)]
        lines[20] = String(String.UnicodeScalarView(kept))
        let modeB = lines[0...20].joined(separator: "\n") + "\n"
        #expect(W06.lines(modeB).count == 22 && modeB.unicodeScalars.suffix(8).elementsEqual((cut + "\n").unicodeScalars))

        let a = try BToA.transpile(
            modeB, gikhPath: W06.storeGikhPath, module: W06.storeModule,
            dictionaries: try W06.dictionaries(project: try W06.storeEntries()), index: nil)
        let out = W06.lines(a.text)
        let expected = W06.lines(try W06.rawText("broken/main.swift.expected"))
        #expect(out.count >= 21, "B→A gave \(out.count) lines")
        if out.count >= 21 {
            W06.expectLines(Array(out[0..<20]), Array(expected[0..<20]), "lines 1–20")
            W06.expectBytes(out[20], "let both = [box, box].map {", "line 21")
        }
        let warnings = W06.warningLines(a.warnings, file: "main.gikh")
        for line in W06.storeAmbiguityWarnings[0..<2] {
            #expect(warnings.contains { W06.sameBytes($0, line) }, "missing warning \(line); got \(warnings)")
        }
    }
}
