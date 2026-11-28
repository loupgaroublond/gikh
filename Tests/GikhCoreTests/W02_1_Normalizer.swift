// W02.1: every allowed pointed letter normalizes to the stored form, whether written as a
// presentation form or with its marks in any order; normalizing is idempotent.
// Plan: docs/w02-test-plan.md section 2. All comparisons are by Unicode scalars.

import Testing
import GikhCore

/// One pointed letter of the sixteen allowed ones.
struct PointedLetter: Sendable, CustomTestStringConvertible {
    let name: String
    let stored: [UInt32]
    let presentation: UInt32?
    var testDescription: String { name }
}

/// An input and the scalars `normalize` must return for it.
struct NormalizeCase: Sendable, CustomTestStringConvertible {
    let input: [UInt32]
    let output: [UInt32]
    let note: String
    init(_ input: [UInt32], _ output: [UInt32], _ note: String = "") {
        self.input = input
        self.output = output
        self.note = note
    }
    /// A case whose output equals its input.
    init(unchanged input: [UInt32], _ note: String = "") { self.init(input, input, note) }
    var testDescription: String {
        let hex = { (v: [UInt32]) in v.map { String($0, radix: 16, uppercase: true) }.joined(separator: " ") }
        return "[\(hex(input))] -> [\(hex(output))] \(note)"
    }
}

/// Expect `normalize(input)` to have exactly the scalars `expected`, and idempotence.
func expectNormalizes(
    _ input: [UInt32], to expected: [UInt32], _ context: String = "",
    sourceLocation: Testing.SourceLocation = #_sourceLocation
) {
    let once = Orthography.normalize(str(input))
    expectScalars(once, expected, "normalize \(context)", sourceLocation: sourceLocation)
    let twice = Orthography.normalize(once)
    expectScalars(twice, once, "idempotence of normalize \(context)", sourceLocation: sourceLocation)
}

@Suite struct W02_1_Normalizer {

    static let letters: [PointedLetter] = [
        PointedLetter(name: "alef patah", stored: [0x05D0, 0x05B7], presentation: 0xFB2E),
        PointedLetter(name: "alef qamats", stored: [0x05D0, 0x05B8], presentation: 0xFB2F),
        PointedLetter(name: "pe dagesh", stored: [0x05E4, 0x05BC], presentation: 0xFB44),
        PointedLetter(name: "pe rafe", stored: [0x05E4, 0x05BF], presentation: 0xFB4E),
        PointedLetter(name: "yiddish yud-yud patah", stored: [0x05F2, 0x05B7], presentation: 0xFB1F),
        PointedLetter(name: "kaf dagesh", stored: [0x05DB, 0x05BC], presentation: 0xFB3B),
        PointedLetter(name: "sin", stored: [0x05E9, 0x05C2], presentation: 0xFB2B),
        PointedLetter(name: "tav dagesh", stored: [0x05EA, 0x05BC], presentation: 0xFB4A),
        PointedLetter(name: "vav dagesh", stored: [0x05D5, 0x05BC], presentation: 0xFB35),
        PointedLetter(name: "yud hiriq", stored: [0x05D9, 0x05B4], presentation: 0xFB1D),
        PointedLetter(name: "bet dagesh", stored: [0x05D1, 0x05BC], presentation: 0xFB31),
        PointedLetter(name: "bet rafe", stored: [0x05D1, 0x05BF], presentation: 0xFB4C),
        PointedLetter(name: "dalet dagesh", stored: [0x05D3, 0x05BC], presentation: 0xFB33),
        PointedLetter(name: "gimel dagesh", stored: [0x05D2, 0x05BC], presentation: 0xFB32),
        PointedLetter(name: "tav rafe (no presentation form)", stored: [0x05EA, 0x05BF], presentation: nil),
        PointedLetter(name: "kaf rafe", stored: [0x05DB, 0x05BF], presentation: 0xFB4D),
    ]

    static var lettersWithPresentation: [PointedLetter] { letters.filter { $0.presentation != nil } }

    // MARK: 2a. Every allowed pointed letter, both ways it can be typed

    @Test func sixteenAllowedLetters() {
        #expect(Self.letters.count == 16)
        #expect(Self.lettersWithPresentation.count == 15)
    }

    @Test("stored form is unchanged", arguments: letters)
    func storedFormIsUnchanged(_ letter: PointedLetter) {
        expectNormalizes(letter.stored, to: letter.stored, letter.name)
    }

    @Test("presentation form becomes the stored form", arguments: lettersWithPresentation)
    func presentationFormBecomesStoredForm(_ letter: PointedLetter) {
        expectNormalizes([letter.presentation!], to: letter.stored, letter.name)
    }

    @Test("letter inside a word, stored and presentation spelling", arguments: letters)
    func letterInsideWord(_ letter: PointedLetter) {
        let prefix: [UInt32] = [0x05D3, 0x05D0]
        let suffix: [UInt32] = [0x05D8]
        let expected = prefix + letter.stored + suffix
        expectNormalizes(expected, to: expected, "\(letter.name) stored in word")
        if let p = letter.presentation {
            expectNormalizes(prefix + [p] + suffix, to: expected, "\(letter.name) presentation in word")
        }
    }

    @Test("presentation forms inside words", arguments: [
        NormalizeCase(
            [0xFB4E, 0x05D5, 0x05E0, 0x05E7, 0x05E6, 0x05D9, 0x05E2],
            [0x05E4, 0x05BF, 0x05D5, 0x05E0, 0x05E7, 0x05E6, 0x05D9, 0x05E2], "pe rafe word"),
        NormalizeCase([0x05E6, 0xFB1F, 0x05D8], [0x05E6, 0x05F2, 0x05B7, 0x05D8], "tsayt"),
        NormalizeCase(
            [0xFB2E, 0x05D1, 0xFB2F, 0x05D2, 0xFB44, 0x05D3, 0xFB4E],
            [0x05D0, 0x05B7, 0x05D1, 0x05D0, 0x05B8, 0x05D2, 0x05E4, 0x05BC, 0x05D3, 0x05E4, 0x05BF],
            "several in one word"),
    ])
    func presentationFormsInsideWords(_ c: NormalizeCase) {
        expectNormalizes(c.input, to: c.output, c.note)
    }

    // MARK: 2b. Marks in any order

    @Test("marks in any order, composed forms with marks", arguments: [
        NormalizeCase([0x05E9, 0x05C2, 0x05BC], [0x05E9, 0x05BC, 0x05C2], "shin: sin dot before dagesh"),
        NormalizeCase(unchanged: [0x05E9, 0x05BC, 0x05C2], "shin: already ordered"),
        NormalizeCase([0xFB2D], [0x05E9, 0x05BC, 0x05C2], "FB2D shin dagesh sin dot"),
        NormalizeCase([0xFB2C], [0x05E9, 0x05BC, 0x05C1], "FB2C shin dagesh shin dot"),
        NormalizeCase([0x05E9, 0x05C1, 0x05BC], [0x05E9, 0x05BC, 0x05C1], "shin: shin dot before dagesh"),
        NormalizeCase([0xFB44, 0x05B7], [0x05E4, 0x05B7, 0x05BC], "pe dagesh form followed by patah"),
        NormalizeCase([0x05D0, 0x05BC, 0x05B8], [0x05D0, 0x05B8, 0x05BC], "alef: dagesh before qamats"),
        NormalizeCase([0x05D1, 0x05BF, 0x05BC, 0x05B4], [0x05D1, 0x05B4, 0x05BC, 0x05BF], "bet: three marks"),
        NormalizeCase([0x05D1, 0x05BC, 0x05BF, 0x05B4], [0x05D1, 0x05B4, 0x05BC, 0x05BF], "bet: three marks, other order"),
        NormalizeCase([0x05F2, 0x05BC, 0x05B7], [0x05F2, 0x05B7, 0x05BC], "yiddish ligature: dagesh before patah"),
        NormalizeCase(
            [0x05D3, 0x05D0, 0x05BC, 0x05B8, 0x05D8], [0x05D3, 0x05D0, 0x05B8, 0x05BC, 0x05D8],
            "inside a word"),
        NormalizeCase(
            [0x05D0, 0x05BC, 0x05B8, 0x05D1, 0x05BF, 0x05BC, 0x05B4],
            [0x05D0, 0x05B8, 0x05BC, 0x05D1, 0x05B4, 0x05BC, 0x05BF], "two runs in one word"),
    ])
    func marksInAnyOrder(_ c: NormalizeCase) {
        expectNormalizes(c.input, to: c.output, c.note)
    }

    /// Every ordered selection of one to three distinct marks, on several base letters, is
    /// put in canonical order (hiriq 14, patah 17, qamats 18, dagesh 21, rafe 23, shin dot 24,
    /// sin dot 25: the array below is already in that order).
    @Test func everyOrderOfUpToThreeMarks() {
        let marksInOrder: [UInt32] = [0x05B4, 0x05B7, 0x05B8, 0x05BC, 0x05BF, 0x05C1, 0x05C2]
        let bases: [UInt32] = [0x05D0, 0x05E9, 0x05F2, 0x05E4, 0x05EA, 0x05F0]
        var selections: [[UInt32]] = []
        for a in marksInOrder {
            selections.append([a])
            for b in marksInOrder where b != a {
                selections.append([a, b])
                for c in marksInOrder where c != a && c != b { selections.append([a, b, c]) }
            }
        }
        #expect(selections.count == 7 + 42 + 210)
        for base in bases {
            for marks in selections {
                let input: [UInt32] = [0x05D3, base] + marks + [0x05D1]
                let sorted = marksInOrder.filter { marks.contains($0) }
                let expected: [UInt32] = [0x05D3, base] + sorted + [0x05D1]
                expectNormalizes(input, to: expected, "base \(String(base, radix: 16)) marks \(marks)")
            }
        }
    }

    /// Repeated marks keep their number: sorting is stable and nothing is dropped.
    @Test func repeatedMarksAreKept() {
        expectNormalizes([0x05D0, 0x05BC, 0x05B7, 0x05BC], to: [0x05D0, 0x05B7, 0x05BC, 0x05BC])
        expectNormalizes([0x05D0, 0x05B7, 0x05B7], to: [0x05D0, 0x05B7, 0x05B7])
    }

    /// A mark run is only reordered right after a Hebrew letter.
    @Test("runs that follow a Hebrew letter are sorted, others are not", arguments: [
        NormalizeCase([0x05D0, 0x0323, 0x05B7], [0x05D0, 0x05B7, 0x0323], "non-Hebrew mark in the run after a Hebrew letter"),
        NormalizeCase(unchanged: [0x05D0, 0x0020, 0x05BC, 0x05B7], "marks after a space are not after a letter"),
        NormalizeCase(unchanged: [0x0061, 0x05BF, 0x05BC], "Hebrew marks after a Latin letter"),
        NormalizeCase(unchanged: [0x0065, 0x0301, 0x0323], "Latin letter with marks out of canonical order"),
        NormalizeCase(unchanged: [0x05BE, 0x05BF, 0x05BC], "marks after a maqaf"),
        NormalizeCase(unchanged: [0x05BF, 0x05BC], "marks at the start of the text"),
    ])
    func markRunsOnlyAfterHebrewLetters(_ c: NormalizeCase) {
        expectNormalizes(c.input, to: c.output, c.note)
    }

    // MARK: Full decomposition table (docs/lexicon-format.md 2.2)

    static let decompositions: [NormalizeCase] = [
        NormalizeCase([0xFB1D], [0x05D9, 0x05B4]), NormalizeCase([0xFB1F], [0x05F2, 0x05B7]),
        NormalizeCase([0xFB2A], [0x05E9, 0x05C1]), NormalizeCase([0xFB2B], [0x05E9, 0x05C2]),
        NormalizeCase([0xFB2C], [0x05E9, 0x05BC, 0x05C1]), NormalizeCase([0xFB2D], [0x05E9, 0x05BC, 0x05C2]),
        NormalizeCase([0xFB2E], [0x05D0, 0x05B7]), NormalizeCase([0xFB2F], [0x05D0, 0x05B8]),
        NormalizeCase([0xFB30], [0x05D0, 0x05BC]), NormalizeCase([0xFB31], [0x05D1, 0x05BC]),
        NormalizeCase([0xFB32], [0x05D2, 0x05BC]), NormalizeCase([0xFB33], [0x05D3, 0x05BC]),
        NormalizeCase([0xFB34], [0x05D4, 0x05BC]), NormalizeCase([0xFB35], [0x05D5, 0x05BC]),
        NormalizeCase([0xFB36], [0x05D6, 0x05BC]), NormalizeCase([0xFB38], [0x05D8, 0x05BC]),
        NormalizeCase([0xFB39], [0x05D9, 0x05BC]), NormalizeCase([0xFB3A], [0x05DA, 0x05BC]),
        NormalizeCase([0xFB3B], [0x05DB, 0x05BC]), NormalizeCase([0xFB3C], [0x05DC, 0x05BC]),
        NormalizeCase([0xFB3E], [0x05DE, 0x05BC]), NormalizeCase([0xFB40], [0x05E0, 0x05BC]),
        NormalizeCase([0xFB41], [0x05E1, 0x05BC]), NormalizeCase([0xFB43], [0x05E3, 0x05BC]),
        NormalizeCase([0xFB44], [0x05E4, 0x05BC]), NormalizeCase([0xFB46], [0x05E6, 0x05BC]),
        NormalizeCase([0xFB47], [0x05E7, 0x05BC]), NormalizeCase([0xFB48], [0x05E8, 0x05BC]),
        NormalizeCase([0xFB49], [0x05E9, 0x05BC]), NormalizeCase([0xFB4A], [0x05EA, 0x05BC]),
        NormalizeCase([0xFB4B], [0x05D5, 0x05B9]), NormalizeCase([0xFB4C], [0x05D1, 0x05BF]),
        NormalizeCase([0xFB4D], [0x05DB, 0x05BF]), NormalizeCase([0xFB4E], [0x05E4, 0x05BF]),
    ]

    @Test("each presentation form with a canonical decomposition", arguments: decompositions)
    func decompositionTable(_ c: NormalizeCase) {
        expectNormalizes(c.input, to: c.output)
        // Also between two letters, so the mark run has a letter before and after it.
        expectNormalizes([0x05D3] + c.input + [0x05D1], to: [0x05D3] + c.output + [0x05D1], "in context")
    }

    /// Every scalar U+FB1D...U+FB4F is either decomposed as in the table or left alone.
    @Test func presentationRangeSweep() {
        var table: [UInt32: [UInt32]] = [:]
        for c in Self.decompositions { table[c.input[0]] = c.output }
        #expect(table.count == 34)
        let untouched: Set<UInt32> = [
            0xFB1E, 0xFB20, 0xFB21, 0xFB22, 0xFB23, 0xFB24, 0xFB25, 0xFB26, 0xFB27, 0xFB28, 0xFB29,
            0xFB37, 0xFB3D, 0xFB3F, 0xFB42, 0xFB45, 0xFB4F,
        ]
        for value in UInt32(0xFB1D)...UInt32(0xFB4F) {
            if let expected = table[value] {
                expectNormalizes([value], to: expected, "U+\(String(value, radix: 16, uppercase: true))")
            } else {
                #expect(untouched.contains(value), "U+\(String(value, radix: 16, uppercase: true)) has no expectation")
                expectNormalizes([value], to: [value], "U+\(String(value, radix: 16, uppercase: true))")
            }
        }
    }

    // MARK: 2c. What does not change

    @Test("these inputs are returned unchanged", arguments: [
        NormalizeCase(unchanged: [0x05F0], "ligature vav-vav"),
        NormalizeCase(unchanged: [0x05F1], "ligature vav-yud"),
        NormalizeCase(unchanged: [0x05F2], "ligature yud-yud"),
        NormalizeCase(unchanged: [0x05D5, 0x05D5], "two vavs are not joined"),
        NormalizeCase(unchanged: [0x05D9, 0x05D9], "two yuds are not joined"),
        NormalizeCase(unchanged: [0x05D9, 0x05D9, 0x05B7], "two yuds plus patah are not turned into the ligature"),
        NormalizeCase(unchanged: [0xFB20], "compatibility form: alternative ayin"),
        NormalizeCase(unchanged: [0xFB21], "compatibility form: wide alef"),
        NormalizeCase(unchanged: [0xFB28], "compatibility form: wide tav"),
        NormalizeCase(unchanged: [0xFB29], "compatibility form: alternative plus"),
        NormalizeCase(unchanged: [0xFB4F], "compatibility form: alef lamed ligature"),
        NormalizeCase(unchanged: [0xFB1E], "judeo-spanish varika"),
        NormalizeCase(unchanged: [0x05E0, 0x05E2, 0x05E6], "non-final tsadi at the end stays"),
        NormalizeCase(unchanged: [0x05E0, 0x05E2, 0x05E5], "final tsadi stays"),
        NormalizeCase(unchanged: [0x05DA, 0x05D0], "final letter before another letter stays"),
        NormalizeCase(unchanged: [0x05F4, 0x0022, 0x05D3], "gershayim and ASCII quote side by side"),
        NormalizeCase(unchanged: [0x0022], "ASCII quote"),
        NormalizeCase(unchanged: [0x05F4], "gershayim"),
        NormalizeCase(unchanged: [0x05BE], "maqaf"),
        NormalizeCase(unchanged: [0x05D0, 0x05BE, 0x05D1], "maqaf between letters"),
        NormalizeCase(unchanged: [], "empty string"),
        NormalizeCase(unchanged: Array("isEmpty".unicodeScalars.map(\.value)), "ASCII"),
        NormalizeCase(unchanged: Array("snake_case_2".unicodeScalars.map(\.value)), "ASCII with underscore and digit"),
        NormalizeCase(unchanged: [0x200B, 0x05D0], "zero-width space is not removed"),
        NormalizeCase(unchanged: [0x1F600, 0x05D0, 0x05B7], "supplementary-plane scalar"),
    ])
    func unchangedInputs(_ c: NormalizeCase) {
        expectNormalizes(c.input, to: c.output, c.note)
    }

    /// The empty string is a plain `String` case too: no crash, no change.
    @Test func emptyStringStaysEmpty() {
        #expect(scalars(Orthography.normalize("")).isEmpty)
    }
}
