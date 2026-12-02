// Task 0158, what a program sees (report: evidence/W09/0157-0158-tests-report.md). The fixture library `Kit`, the
// wrapper the generator writes for it and a client (Tests/Fixtures/T0157/clients/modify.swift.txt) are compiled
// and run. The client prints, for the original member and for its wrapper: how often a default expression with a
// side effect runs, whether a mutation in place keeps the value's buffer (the address of an array's storage
// before and after `append`), and how often an original getter and setter are called.
//
// RED at the head: through the wrapper the default runs twice under `append` with the key missing, and every
// mutation in place copies the buffer. The control passes at the head.

import Foundation
import Testing
import GikhCore

@Suite struct T0158_2_ModifyRun {

    @Test(arguments: [false, true])
    func everyWrapperCountsAndCopiesAsItsOriginal(optimized: Bool) throws {
        let work = try W08R.temporaryDirectory("t0158")
        defer { try? FileManager.default.removeItem(at: work) }
        guard let output = try T0157.runFixtureClient("modify.swift.txt", generation: try T0157.generation(), optimized: optimized, in: work)
        else { return }
        for line in T0157.sides(output) {
            #expect(line.wrapper == line.original, "\(line.name): the wrapper \(line.wrapper), the original \(line.original)")
        }
        #expect(output == (try T0157.fixture.text("clients/modify.expected.txt")), "\(output)")
    }

    @Test func plainReadsAndAssignmentsAlreadyAgreeAndTheOriginalSideIsTheFixtures() throws {
        // Passes at the head: reading and assigning through a wrapper is not what changes, and must not change
        // (a wrapper with `get` and `_modify` only would read an original before assigning it).
        let work = try W08R.temporaryDirectory("t0158")
        defer { try? FileManager.default.removeItem(at: work) }
        guard let output = try T0157.runFixtureClient("modify.swift.txt", generation: try T0157.generation(), optimized: false, in: work)
        else { return }
        let actual = T0157.sides(output)
        let expected = T0157.sides(try T0157.fixture.text("clients/modify.expected.txt"))
        #expect(actual.map(\.name) == expected.map(\.name))
        #expect(actual.map(\.original) == expected.map(\.original), "\(output)")
        let unchanged = [
            "append, key present", "assign, key missing", "read, key missing", "computed property, +=", "computed property, =",
            "computed property, read", "get/set subscript, +=", "get/set subscript, =", "nonmutating",
        ]
        for line in actual where unchanged.contains(line.name) {
            #expect(line.wrapper == line.original, "\(line.name)")
        }
        #expect(actual.count == 14)
    }
}
