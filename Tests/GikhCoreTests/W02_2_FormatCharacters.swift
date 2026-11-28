// W02.2: a name containing any format character (U+200B-U+200F, U+202A-U+202E,
// U+2060-U+206F) is rejected with an error that gives the position.
// Plan: docs/w02-test-plan.md section 3. Positions are 0-based offsets in Unicode scalars.
//
// Note: the criterion in gikh-handover.md and the design doc list U+200B-U+200D; the plan and
// docs/lexicon-format.md 2.3 also forbid U+200E and U+200F (the bidi marks Gikh itself uses).

import Testing
import GikhCore

struct ScalarValue: Sendable, CustomTestStringConvertible {
    let value: UInt32
    var scalar: Unicode.Scalar { Unicode.Scalar(value)! }
    var testDescription: String { "U+" + String(value, radix: 16, uppercase: true) }
}

struct PositionCase: Sendable, CustomTestStringConvertible {
    let name: [UInt32]
    let offset: Int
    let scalar: UInt32
    let note: String
    var testDescription: String { note }
}

@Suite struct W02_2_FormatCharacters {

    /// The first and last scalar of each forbidden range, and the members in between that the
    /// plan lists (the full range is swept by `sweepOfTheWholeUnicodeRange`).
    static let rejected: [ScalarValue] = [
        0x200B, 0x200C, 0x200D, 0x200E, 0x200F,
        0x202A, 0x202B, 0x202C, 0x202D, 0x202E,
        0x2060, 0x2065, 0x2066, 0x2067, 0x2068, 0x2069, 0x206F,
    ].map(ScalarValue.init)

    /// One just outside each range, which must be accepted.
    static let accepted: [ScalarValue] = [
        0x200A, 0x2010, 0x2029, 0x2028, 0x202F, 0x205F, 0x2070,
    ].map(ScalarValue.init)

    // MARK: 3a. Range boundaries and members are rejected

    @Test("a forbidden scalar between two letters is rejected with its offset", arguments: rejected)
    func rejectsForbiddenScalar(_ s: ScalarValue) {
        let name = str(0x05D0, s.value, 0x05D1)
        expectError(.formatCharacterInName(name: name, scalarOffset: 1, scalar: s.scalar)) {
            try Orthography.validateName(name)
        }
        #expect(Orthography.isForbiddenFormatCharacter(s.scalar), "\(s.testDescription)")
    }

    // MARK: 3b. Neighbours are accepted

    @Test("a scalar just outside the ranges is accepted", arguments: accepted)
    func acceptsNeighbour(_ s: ScalarValue) {
        let name = str(0x05D0, s.value, 0x05D1)
        #expect(thrownError { try Orthography.validateName(name) } == nil, "\(s.testDescription)")
        #expect(!Orthography.isForbiddenFormatCharacter(s.scalar), "\(s.testDescription)")
    }

    // MARK: 3c. Sweeps

    @Test func sweepOfTheDesignRangeU2000ToU207F() {
        for value in UInt32(0x2000)...UInt32(0x207F) {
            let expected =
                (0x200B...0x200F).contains(value) || (0x202A...0x202E).contains(value)
                || (0x2060...0x206F).contains(value)
            let actual = Orthography.isForbiddenFormatCharacter(Unicode.Scalar(value)!)
            #expect(actual == expected, "U+\(String(value, radix: 16, uppercase: true)): got \(actual)")
        }
    }

    /// Exactly the three ranges are forbidden: not one other scalar anywhere in Unicode.
    @Test func sweepOfAllUnicodeScalars() {
        var forbidden: [UInt32] = []
        for value in UInt32(0)...UInt32(0x10FFFF) {
            guard let scalar = Unicode.Scalar(value) else { continue }
            if Orthography.isForbiddenFormatCharacter(scalar) { forbidden.append(value) }
        }
        let expected: [UInt32] =
            Array(0x200B...0x200F) + Array(0x202A...0x202E) + Array(0x2060...0x206F)
        #expect(forbidden == expected, "forbidden scalars: \(forbidden.map { String($0, radix: 16) })")
    }

    @Test("every scalar of every range is rejected by validateName with its offset", arguments: [
        UInt32(0x200B)...UInt32(0x200F), UInt32(0x202A)...UInt32(0x202E), UInt32(0x2060)...UInt32(0x206F),
    ])
    func everyScalarOfARangeIsRejected(_ range: ClosedRange<UInt32>) {
        for value in range {
            let name = str(0x05D3, 0x05D0, value, 0x05D8)
            expectError(.formatCharacterInName(name: name, scalarOffset: 2, scalar: Unicode.Scalar(value)!)) {
                try Orthography.validateName(name)
            }
        }
    }

    // MARK: 3d. Positions

    static let positions: [PositionCase] = [
        PositionCase(name: [0x200B, 0x05D0, 0x05D1], offset: 0, scalar: 0x200B, note: "at the start"),
        PositionCase(name: [0x05D0, 0x05D1, 0x2069], offset: 2, scalar: 0x2069, note: "at the end"),
        PositionCase(
            name: [0x05E4, 0x05BF, 0x05D0, 0x2067, 0x05D1], offset: 3, scalar: 0x2067,
            note: "after a pointed letter: offsets count scalars, not characters"),
        PositionCase(
            name: [0xFB2E, 0x200B], offset: 1, scalar: 0x200B,
            note: "presentation form is not normalized first"),
        PositionCase(
            name: [0x05D0, 0x200D, 0x05D1, 0x202E], offset: 1, scalar: 0x200D,
            note: "two forbidden scalars: the first is reported"),
        PositionCase(
            name: [0x05D3, 0x05D0, 0x05D8, 0x05DF, 0x05BE, 0x2066, 0x05D6], offset: 5, scalar: 0x2066,
            note: "after a maqaf"),
        PositionCase(
            name: [0x10400, 0x200B], offset: 1, scalar: 0x200B,
            note: "after a supplementary-plane scalar: not UTF-16 units"),
        PositionCase(
            name: [0x0061, 0x0301, 0x0062, 0x202A], offset: 3, scalar: 0x202A,
            note: "after a Latin letter with a combining mark"),
        PositionCase(
            name: [0x05D0, 0x05B7, 0x05D1, 0x05BC, 0x206F], offset: 4, scalar: 0x206F,
            note: "after two pointed letters"),
        PositionCase(
            name: [0x05D0, 0x005F, 0x0031, 0x200F], offset: 3, scalar: 0x200F,
            note: "after an underscore and a digit"),
    ]

    @Test("the first forbidden scalar is reported at its scalar offset", arguments: positions)
    func reportsPosition(_ c: PositionCase) {
        let name = str(c.name)
        expectError(
            .formatCharacterInName(name: name, scalarOffset: c.offset, scalar: Unicode.Scalar(c.scalar)!)
        ) {
            try Orthography.validateName(name)
        }
    }

    // MARK: 3e. Accepted names

    @Test("names without a format character are accepted", arguments: [
        [UInt32](), Array("דאטן".unicodeScalars.map(\.value)), Array("״דאטן".unicodeScalars.map(\.value)),
        Array("נעץ־זיצונג".unicodeScalars.map(\.value)), Array("_x".unicodeScalars.map(\.value)),
        Array("isEmpty".unicodeScalars.map(\.value)), [0x05D0, 0x05B7, 0x05D1],
        [0xFB2E, 0x05D1], [0x05D0, 0x2010, 0x05D1],
    ])
    func acceptsName(_ name: [UInt32]) {
        #expect(thrownError { try Orthography.validateName(str(name)) } == nil, "\(name)")
    }
}
