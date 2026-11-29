// W05.10 (verify half, task 0086 item 1): `verify`'s last step compares B→C→B with the file BYTE
// for byte. Nothing in the public API reaches a marker-only difference: by the time step 5 runs,
// the markers of the file are exactly fmt's (step 4), and C→B re-annotates its own output with the
// same annotator, so a C→B that restores the same tokens always gives fmt's markers back. Only a
// token difference can occur, and the token walk would then name it. A mutation that strips
// markers before the comparison therefore stays green (review N1).
// HELD BACK: needs the seam below. To be added as Tests/GikhCoreTests/W05_10_VerifyByteComparison.swift.
//
// Assumed declaration (GikhCore, public; the existing `verify(_:gikhPath:)` calls it with
// `CToB.transpile(modeC.text, sourceMap: modeC.sourceMap, keywords: keywords)` and does nothing else
// differently):
//
//   extension Verifier {
//       public func verify(
//           _ text: String, gikhPath: String,
//           restoring restore: (ModeCFile, KeywordTable) throws(CToBError) -> String
//       ) -> [VerifyProblem]
//   }

import Foundation
import Testing
import GikhCore

@Suite struct W05_10_VerifyByteComparison {

    static let path = "/fixtures/code.gikh"

    static func text() throws -> String { try W05.fixture("fmt/code.expected") }

    /// The real C→B, then `change` applied to its output.
    static func problems(changing change: @escaping (String) -> String) throws -> [VerifyProblem] {
        try W05.verifier().verify(
            try text(), gikhPath: path,
            restoring: { (modeC, keywords) throws(CToBError) -> String in
                change(try CToB.transpile(modeC.text, sourceMap: modeC.sourceMap, keywords: keywords))
            })
    }

    /// 1-based (line, column) of scalar `index` of `text`.
    static func lineColumn(_ index: Int, in text: String) -> (Int, Int) {
        var line = 1, column = 1
        for scalar in text.unicodeScalars.prefix(index) {
            if scalar == "\n" { line += 1; column = 1 } else { column += 1 }
        }
        return (line, column)
    }

    @Test func aRestoredTextEqualToTheFileIsNoProblem() throws {
        #expect(try Self.problems(changing: { $0 }).isEmpty)
    }

    @Test func droppingOneMarkerIsOneProblemAtThatScalar() throws {
        let text = try Self.text()
        let pdi = try #require(Array(text.unicodeScalars).firstIndex(of: "\u{2069}"))
        let (line, column) = Self.lineColumn(pdi, in: text)
        let problems = try Self.problems(changing: {
            var s = Array($0.unicodeScalars)
            s.remove(at: s.firstIndex(of: "\u{2069}")!)
            return String(String.UnicodeScalarView(s))
        })
        #expect(problems.map { fpLine($0) } == [fpLine(line, column, "B\u{2192}C\u{2192}B changes \"\" to \"\"")])
        #expect(problems.map { fp($0.kind) } == [fp(VerifyProblem.Kind.roundTripChanges(from: "", to: ""))])
    }

    @Test func replacingOneMarkerByAnotherIsOneProblemAtThatScalar() throws {
        let text = try Self.text()
        let problems = try Self.problems(changing: {
            var s = Array($0.unicodeScalars)
            s[s.firstIndex(of: "\u{2067}")!] = "\u{2066}"
            return String(String.UnicodeScalarView(s))
        })
        let rli = try #require(Array(text.unicodeScalars).firstIndex(of: "\u{2067}"))
        let (line, column) = Self.lineColumn(rli, in: text)
        #expect(problems.map { fpLine($0) } == [fpLine(line, column, "B\u{2192}C\u{2192}B changes \"\" to \"\"")])
    }

    @Test func aChangedTokenIsStillNamedByTheTokenWalk() throws {
        let problems = try Self.problems(changing: {
            $0.replacingOccurrences(of: "\u{05D0}\u{05D9}\u{05DE}\u{05E4}\u{05D0}\u{05E8}\u{05D8}", with: "\u{05D0}\u{05D9}\u{05DE}\u{05E4}\u{05D0}\u{05E8}\u{05E1}")
        })
        #expect(problems.count == 1)
        guard let first = problems.first, case .roundTripChanges(let from, let to) = first.kind else {
            Issue.record("expected a roundTripChanges problem, got \(problems.map { fpLine($0) })")
            return
        }
        #expect(scalars(from) == [0x05D0, 0x05D9, 0x05DE, 0x05E4, 0x05D0, 0x05E8, 0x05D8])
        #expect(scalars(to) == [0x05D0, 0x05D9, 0x05DE, 0x05E4, 0x05D0, 0x05E8, 0x05E1])
    }
}
