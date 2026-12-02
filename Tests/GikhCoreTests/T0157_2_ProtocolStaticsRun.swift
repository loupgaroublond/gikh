// Task 0157, what a program sees (report: evidence/W09/0157-0158-tests-report.md). The fixture library `Kit` is
// compiled from its source (Tests/Fixtures/T0157/kit/Kit.swift.txt), the wrapper the generator writes for it is
// compiled as its module, and a client (clients/statics.swift.txt) prints, for each static, which declaration the
// English implicit member reaches and which the wrapper reaches. Every static of `Kit` says in its value which
// declaration it is, so here the difference that the SDK hides is visible.
//
// RED at the head: `red` reaches `Ink.red` (the concrete type's), `faint` and `standard` reach the refining
// protocol's, `tinted` the concrete type's function, `dot` the concrete type's. The control passes at the head.

import Foundation
import Testing
import GikhCore

@Suite struct T0157_2_ProtocolStaticsRun {

    @Test(arguments: [false, true])
    func everyWrapperReachesTheDeclarationTheEnglishReaches(optimized: Bool) throws {
        let work = try W08R.temporaryDirectory("t0157")
        defer { try? FileManager.default.removeItem(at: work) }
        guard let output = try T0157.runFixtureClient("statics.swift.txt", generation: try T0157.generation(), optimized: optimized, in: work)
        else { return }
        for line in T0157.sides(output) {
            #expect(line.wrapper == line.original, "\(line.name): the wrapper reaches \(line.wrapper), the English \(line.original)")
        }
        #expect(output == (try T0157.fixture.text("clients/statics.expected.txt")), "\(output)")
    }

    @Test func theLinesThatNeedNoRuleAgreeAndTheEnglishSideIsTheFixtures() throws {
        // Passes at the head: the fixture and today's wrappers compile and run; a static declared nowhere else,
        // the type's own statics and an unconstrained extension's static already agree; and the English side of
        // every line is what the expected file says (the fixture itself is not what changes).
        let work = try W08R.temporaryDirectory("t0157")
        defer { try? FileManager.default.removeItem(at: work) }
        guard let output = try T0157.runFixtureClient("statics.swift.txt", generation: try T0157.generation(), optimized: false, in: work)
        else { return }
        let actual = T0157.sides(output)
        let expected = T0157.sides(try T0157.fixture.text("clients/statics.expected.txt"))
        #expect(actual.map(\.name) == expected.map(\.name))
        #expect(actual.map(\.original) == expected.map(\.original), "\(output)")
        for line in actual where ["only", "own red", "own blue", "family"].contains(line.name) {
            #expect(line.wrapper == line.original, "\(line.name)")
        }
        #expect(actual.count == 10)
    }
}
