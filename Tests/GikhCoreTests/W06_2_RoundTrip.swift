// W06.2: A→B→A gives the Mode A input back byte for byte on the covered corpus, with no warning.
// Plan: docs/w06-test-plan.md section 3 (the script check W06.2.sh is separate).

import Foundation
import Testing
import GikhCore

@Suite struct W06_2_RoundTrip {

    @Test(arguments: W06.coveredCorpus)
    func aToBToAIsByteExact(name: String) throws {
        let b = try W06.aToB(name)
        let a = try BToA.transpile(
            b.text, gikhPath: "\(name).gikh", module: W06.corpusModule,
            dictionaries: try W06.dictionaries(project: try W06.projectP6()), index: nil)
        W06.expectBytes(a.text, try W06.modeA(name), "\(name): A→B→A text")
        W06.expectLines(W06.warningLines(a.warnings, file: "\(name).gikh"), [], "\(name): B→A warnings")
    }

    @Test func rewritesComeBackAsTheSameValuesWrittenDifferently() throws {
        let b = try W06.aToB("rewrites")
        let a = try BToA.transpile(
            b.text, gikhPath: "rewrites.gikh", module: W06.corpusModule,
            dictionaries: try W06.dictionaries(project: try W06.projectP6()), index: nil)
        let backslash = "\u{5C}"
        let expected =
            "let path = \"a" + backslash + "u{2F}(b)\"\n"
            + "let raw = #\"c" + backslash + "#u{2F}#(d)\"#\n"
            + "let digits = #/[0-9]+/#\n"
        W06.expectBytes(a.text, expected, "rewrites: A→B→A text")
        W06.expectLines(W06.warningLines(a.warnings, file: "rewrites.gikh"), [], "rewrites: B→A warnings")
    }
}
