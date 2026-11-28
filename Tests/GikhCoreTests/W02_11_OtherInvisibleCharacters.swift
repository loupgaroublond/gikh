// W02.11 (task 0026, review finding S1): a name rejects every bidi control and every
// default-ignorable character, not only the ranges of W02.2. Same error and same position
// convention as W02.2: `formatCharacterInName`, 0-based offset in Unicode scalars, the first
// offender is reported, nothing is normalized first.
//
// `Orthography.isForbiddenFormatCharacter` is NOT asserted for the new scalars: the locked
// W02.2 test `sweepOfAllUnicodeScalars` pins that predicate to the three design ranges, so the
// implementation must reject the new scalars in `validateName` through another predicate (or
// the lock of that test must be changed by the lock-change process).

import Testing
import GikhCore

struct InvisiblePositionCase: Sendable, CustomTestStringConvertible {
    let name: [UInt32]
    let offset: Int
    let scalar: UInt32
    let note: String
    var testDescription: String { note }
}

@Suite struct W02_11_OtherInvisibleCharacters {

    /// The scalars the orchestrator's decision names, one or two members of each range.
    static let named: [ScalarValue] = [
        0x061C, 0x00AD, 0xFEFF, 0x180E, 0x034F, 0x115F, 0x1160, 0x17B4, 0x17B5, 0x3164, 0xFFA0,
        0xFE00, 0xFE01, 0xFE0E, 0xFE0F,
        0xE0000, 0xE0001, 0xE0020, 0xE007F, 0xE0100, 0xE01EF, 0xE0FFF,
    ].map(ScalarValue.init)

    // MARK: Named scalars

    @Test("a named invisible scalar between two letters is rejected with its offset", arguments: named)
    func rejectsNamedScalar(_ s: ScalarValue) {
        let name = str(0x05D0, s.value, 0x05D1)
        expectError(.formatCharacterInName(name: name, scalarOffset: 1, scalar: s.scalar)) {
            try Orthography.validateName(name)
        }
    }

    @Test("a named invisible scalar alone, first and last is rejected", arguments: named)
    func rejectsNamedScalarAtTheEnds(_ s: ScalarValue) {
        expectError(.formatCharacterInName(name: str(s.value), scalarOffset: 0, scalar: s.scalar)) {
            try Orthography.validateName(str(s.value))
        }
        let atEnd = str(0x05D3, 0x05D0, 0x05D8, s.value)
        expectError(.formatCharacterInName(name: atEnd, scalarOffset: 3, scalar: s.scalar)) {
            try Orthography.validateName(atEnd)
        }
    }

    @Test("a named invisible scalar in a Latin name is rejected too", arguments: named)
    func rejectsNamedScalarInLatinName(_ s: ScalarValue) {
        let name = str(0x0069, 0x0073, s.value, 0x0045)
        expectError(.formatCharacterInName(name: name, scalarOffset: 2, scalar: s.scalar)) {
            try Orthography.validateName(name)
        }
    }

    // MARK: Whole ranges

    @Test("every scalar of the added ranges is rejected with its offset", arguments: [
        UInt32(0xFE00)...UInt32(0xFE0F), UInt32(0xE0000)...UInt32(0xE0FFF),
    ])
    func everyScalarOfARangeIsRejected(_ range: ClosedRange<UInt32>) {
        for value in range {
            let name = str(0x05D3, 0x05D0, value, 0x05D8)
            expectError(.formatCharacterInName(name: name, scalarOffset: 2, scalar: Unicode.Scalar(value)!)) {
                try Orthography.validateName(name)
            }
        }
    }

    /// Every scalar that Unicode marks as a default-ignorable code point or a bidi control is
    /// rejected, wherever it sits (the sweep also covers the scalars the design already lists).
    @Test func everyDefaultIgnorableAndBidiControlScalarIsRejected() {
        var checked = 0
        for value in UInt32(0)...UInt32(0x10FFFF) {
            guard let scalar = Unicode.Scalar(value) else { continue }
            guard scalar.properties.isDefaultIgnorableCodePoint || scalar.properties.isBidiControl else { continue }
            checked += 1
            let name = str(0x05D0, value, 0x05D1)
            expectError(.formatCharacterInName(name: name, scalarOffset: 1, scalar: scalar)) {
                try Orthography.validateName(name)
            }
        }
        #expect(checked > 4000, "the property sweep found only \(checked) scalars")
    }

    // MARK: Positions

    static let positions: [InvisiblePositionCase] = [
        InvisiblePositionCase(name: [0x061C, 0x05D0], offset: 0, scalar: 0x061C, note: "Arabic letter mark at the start"),
        InvisiblePositionCase(name: [0x05D0, 0x05D1, 0x00AD], offset: 2, scalar: 0x00AD, note: "soft hyphen at the end"),
        InvisiblePositionCase(
            name: [0x05E4, 0x05BF, 0x05D0, 0xFEFF, 0x05D1], offset: 3, scalar: 0xFEFF,
            note: "after a pointed letter: offsets count scalars, not characters"),
        InvisiblePositionCase(
            name: [0xFB2E, 0x180E], offset: 1, scalar: 0x180E,
            note: "presentation form is not normalized first"),
        InvisiblePositionCase(
            name: [0x05D0, 0x034F, 0x05D1, 0x200B], offset: 1, scalar: 0x034F,
            note: "two offenders, one old and one new: the first is reported"),
        InvisiblePositionCase(
            name: [0x05D0, 0x200B, 0x05D1, 0x3164], offset: 1, scalar: 0x200B,
            note: "two offenders, the old one first"),
        InvisiblePositionCase(
            name: [0x05D3, 0x05D0, 0x05D8, 0x05DF, 0x05BE, 0xFE0F, 0x05D6], offset: 5, scalar: 0xFE0F,
            note: "after a maqaf"),
        InvisiblePositionCase(
            name: [0x10400, 0xE0001], offset: 1, scalar: 0xE0001,
            note: "after a supplementary-plane scalar: not UTF-16 units"),
        InvisiblePositionCase(
            name: [0x0061, 0x0301, 0x0062, 0xFFA0], offset: 3, scalar: 0xFFA0,
            note: "after a Latin letter with a combining mark"),
        InvisiblePositionCase(
            name: [0x05D0, 0x05B7, 0x05D1, 0x05BC, 0x115F], offset: 4, scalar: 0x115F,
            note: "after two pointed letters"),
        InvisiblePositionCase(
            name: [0x05D0, 0x005F, 0x0031, 0x17B5], offset: 3, scalar: 0x17B5,
            note: "after an underscore and a digit"),
        InvisiblePositionCase(
            name: [0x0061, 0xE0100, 0xE0101], offset: 1, scalar: 0xE0100,
            note: "a run of variation selectors: the first is reported"),
    ]

    @Test("the first invisible scalar is reported at its scalar offset", arguments: positions)
    func reportsPosition(_ c: InvisiblePositionCase) {
        let name = str(c.name)
        expectError(
            .formatCharacterInName(name: name, scalarOffset: c.offset, scalar: Unicode.Scalar(c.scalar)!)
        ) {
            try Orthography.validateName(name)
        }
    }

    // MARK: Still accepted

    @Test("letters, marks, Hebrew points, maqaf and gershayim stay accepted", arguments: [
        [UInt32](), [0x05D3, 0x05D0, 0x05D8, 0x05DF], [0x05F4, 0x05D3, 0x05D0, 0x05D8, 0x05DF],
        [0x05D3, 0x05D0, 0x05D8, 0x05DF, 0x05BE, 0x05D6, 0x05D9, 0x05E6, 0x05DF], [0x05D0, 0x05B7, 0x05D1],
        [0xFB2E, 0x05D1], [0x05E4, 0x05BF, 0x05D0], [0x05E9, 0x05BC, 0x05C2],
        [0x05D0, 0x05B0, 0x05B1, 0x05B2, 0x05B3, 0x05B4, 0x05B5, 0x05B6, 0x05B9, 0x05BA, 0x05BB],
        [0x05D0, 0x05C1, 0x05C2, 0x05C4, 0x05C5, 0x05C7, 0x05F3, 0x05F4],
        [0x0069, 0x0073, 0x0045, 0x006D, 0x0070, 0x0074, 0x0079, 0x005F, 0x0031],
        [0x0061, 0x0301, 0x0062], [0x0627, 0x0644, 0x0639], [0x10400, 0x0061],
        [0x05D0, 0x2010, 0x05D1], [0x05D0, 0x2028, 0x05D1],
    ])
    func acceptsName(_ name: [UInt32]) {
        #expect(thrownError { try Orthography.validateName(str(name)) } == nil, "\(name)")
    }

    /// Every letter, mark and digit that is not default-ignorable and not a bidi control is
    /// accepted: the new rule removes the invisible scalars and nothing else.
    @Test func everyOtherLetterMarkAndDigitIsAccepted() {
        var checked = 0
        var rejected: [String] = []
        for value in UInt32(0)...UInt32(0x10FFFF) {
            guard let scalar = Unicode.Scalar(value) else { continue }
            if scalar.properties.isDefaultIgnorableCodePoint || scalar.properties.isBidiControl { continue }
            switch scalar.properties.generalCategory {
            case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
                .nonspacingMark, .spacingMark, .enclosingMark, .decimalNumber:
                break
            default:
                continue
            }
            checked += 1
            if thrownError({ try Orthography.validateName(str(0x05D0, value, 0x05D1)) }) != nil {
                rejected.append("U+" + String(value, radix: 16, uppercase: true))
            }
        }
        #expect(checked > 100_000, "the sweep covered only \(checked) scalars")
        #expect(rejected.isEmpty, "wrongly rejected: \(rejected.prefix(20))")
    }

    // MARK: A project dictionary applies the same rule to its Yiddish names

    @Test("a project dictionary entry whose yiddish has a newly forbidden scalar is rejected at its offset", arguments: [
        ScalarValue(value: 0x061C), ScalarValue(value: 0x00AD), ScalarValue(value: 0xFEFF),
        ScalarValue(value: 0xFE0F), ScalarValue(value: 0xE0001),
    ])
    func projectDictionaryRejectsIt(_ s: ScalarValue) {
        // The invisible scalar goes into the YAML as an escape (libyaml refuses a raw U+FEFF),
        // written here as a backslash, a `u` or `U`, and the hex digits, built at run time.
        let hex = String(s.value, radix: 16, uppercase: true)
        let escape = s.value > 0xFFFF
            ? "\\" + "U" + String(repeating: "0", count: 8 - hex.count) + hex
            : "\\" + "u" + String(repeating: "0", count: 4 - hex.count) + hex
        let text = W02.projectText([
            "{namespace: App, english: items, yiddish: \"" + str(0x05D3, 0x05D0) + escape + str(0x05D8) + "\"}"
        ])
        expectError(
            .invalidValue(
                Loc(file: "t.yaml", line: 3), key: "yiddish",
                problem: .disallowedCharacter(scalarOffset: 2, scalar: s.scalar))
        ) {
            try ProjectDictionary.load(SourceText(text: text, file: "t.yaml"))
        }
    }
}
