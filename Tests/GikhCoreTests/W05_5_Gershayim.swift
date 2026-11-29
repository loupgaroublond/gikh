// W05.5: ״ (U+05F4) and `"` (U+0022) are never swapped; a mixed fixture comes out unchanged
// apart from markers.
// Plan: docs/w05-test-plan.md section 6. Fixture: Tests/Fixtures/W05/fmt/gershayim. Item 1 is the
// exact byte comparison; the insertion check (item 3) is an extra assertion next to it and
// removes nothing from either text.

import Testing
import GikhCore

@Suite struct W05_5_Gershayim {

    static func check(spellings: SpellingTable, _ label: String) throws {
        let x = try W05.fixture("fmt/gershayim.gikh")
        let y = try W05.fixture("fmt/gershayim.expected")
        let out = try W05.fmt(x, spellings: spellings)

        // 1. Exact bytes.
        expectBytes(out, y, "\(label): fmt(gershayim.gikh)")

        // 2. Counts of ״ and ".
        #expect(W05.count("\u{05F4}", in: x) == 12, "\(label): U+05F4 in the input")
        #expect(W05.count("\u{0022}", in: x) == 12, "\(label): U+0022 in the input")
        #expect(W05.count("\u{05F4}", in: out) == W05.count("\u{05F4}", in: x), "\(label): U+05F4 in the output")
        #expect(W05.count("\u{0022}", in: out) == W05.count("\u{0022}", in: x), "\(label): U+0022 in the output")

        // 3. Insertion only.
        let violation = insertionOnlyViolation(output: out, input: x)
        #expect(violation == nil, "\(label): \(violation ?? "")")
    }

    @Test func gershayimAndQuotesAreKeptWithTheFixtureSpellingTable() throws {
        try Self.check(spellings: try W05.spellings(), "S5")
    }

    @Test func gershayimAndQuotesAreKeptWithNoSpellingTable() throws {
        try Self.check(spellings: SpellingTable.none, "none")
    }

    /// The insertion check itself: it accepts added markers and rejects anything else.
    @Test func theInsertionCheckRejectsASwapAndAcceptsMarkers() {
        #expect(insertionOnlyViolation(output: "\u{200F}\u{2067}a\u{2069}", input: "a") == nil)
        #expect(insertionOnlyViolation(output: "\u{05F4}", input: "\u{0022}") != nil)
        #expect(insertionOnlyViolation(output: "\u{0022}", input: "\u{05F4}") != nil)
        #expect(insertionOnlyViolation(output: "a", input: "ab") != nil)
    }
}
