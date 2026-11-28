// W02.12 (task 0027, review finding S2): a project dictionary entry whose `yiddish` contains a
// Latin letter fails to load. The error is the existing
// `invalidValue(<entry line>, key: "yiddish", problem: .disallowedCharacter(scalarOffset:scalar:))`
// (the error the format character rule already uses for this key), where the offset is the
// 0-based scalar offset, in the whole `yiddish` value (labels included), of the first Latin
// letter and `scalar` is that letter. Digits stay allowed. The first entry of a file is on
// line 3 (docs/lexicon-format.md section 8).

import Testing
import GikhCore

struct LatinCase: Sendable, CustomTestStringConvertible {
    let note: String
    /// The `yiddish` value as scalar values.
    let yiddish: [UInt32]
    let offset: Int
    let scalar: UInt32
    var testDescription: String { note }
}

@Suite struct W02_12_LatinInProjectDictionary {

    private static let t3 = Loc(file: "t.yaml", line: 3)

    private static func entryLine(_ yiddish: String, english: String = "items", namespace: String = "App") -> String {
        "{namespace: \(namespace), english: \"\(english)\", yiddish: \"\(yiddish)\"}"
    }

    // The word below is the placeholder דאטן (U+05D3 U+05D0 U+05D8 U+05DF).
    private static let dat: [UInt32] = [0x05D3, 0x05D0, 0x05D8, 0x05DF]

    static let rejected: [LatinCase] = [
        LatinCase(note: "the whole name is Latin", yiddish: Array("TripStore".unicodeScalars.map(\.value)), offset: 0, scalar: 0x54),
        LatinCase(note: "a lower-case Latin name", yiddish: Array("trip".unicodeScalars.map(\.value)), offset: 0, scalar: 0x74),
        LatinCase(note: "a Latin letter after a Yiddish word", yiddish: dat + [0x78], offset: 4, scalar: 0x78),
        LatinCase(note: "an upper-case Latin letter after a Yiddish word", yiddish: dat + [0x58], offset: 4, scalar: 0x58),
        LatinCase(note: "a Latin letter before a Yiddish word", yiddish: [0x61] + dat, offset: 0, scalar: 0x61),
        LatinCase(note: "a Latin letter inside a Yiddish word", yiddish: [0x05D3, 0x05D0, 0x7A, 0x05D8], offset: 2, scalar: 0x7A),
        LatinCase(note: "after a leading gershayim", yiddish: [0x05F4] + dat + [0x4B], offset: 5, scalar: 0x4B),
        LatinCase(note: "after a maqaf", yiddish: dat + [0x05BE, 0x5A, 0x05D0], offset: 5, scalar: 0x5A),
        LatinCase(note: "after a digit", yiddish: dat + [0x33, 0x64], offset: 5, scalar: 0x64),
        LatinCase(note: "after an underscore", yiddish: [0x5F] + dat + [0x5F, 0x71], offset: 6, scalar: 0x71),
        LatinCase(note: "a Latin letter with a diacritic (U+00E9)", yiddish: dat + [0xE9], offset: 4, scalar: 0xE9),
        LatinCase(note: "a Latin letter in the Latin Extended block (U+0142)", yiddish: dat + [0x0142], offset: 4, scalar: 0x0142),
        LatinCase(note: "the first Latin letter is reported", yiddish: dat + [0x62, 0x05D0, 0x63], offset: 4, scalar: 0x62),
        LatinCase(note: "Latin letters at the boundaries of the ASCII ranges: A", yiddish: [0x41], offset: 0, scalar: 0x41),
        LatinCase(note: "Latin letters at the boundaries of the ASCII ranges: Z", yiddish: [0x5A], offset: 0, scalar: 0x5A),
        LatinCase(note: "Latin letters at the boundaries of the ASCII ranges: a", yiddish: [0x61], offset: 0, scalar: 0x61),
        LatinCase(note: "Latin letters at the boundaries of the ASCII ranges: z", yiddish: [0x7A], offset: 0, scalar: 0x7A),
    ]

    @Test("a Latin letter in the yiddish base name is rejected at its offset", arguments: rejected)
    func rejectsLatinInBaseName(_ c: LatinCase) {
        let yiddish = str(c.yiddish)
        expectError(
            .invalidValue(Self.t3, key: "yiddish", problem: .disallowedCharacter(scalarOffset: c.offset, scalar: Unicode.Scalar(c.scalar)!))
        ) {
            try ProjectDictionary.load(SourceText(text: W02.projectText([Self.entryLine(yiddish)]), file: "t.yaml"))
        }
    }

    @Test func rejectsLatinInAnArgumentLabel() {
        // "<דאטן>(trip:)": the offset counts the base name, the parenthesis and the label so far.
        let yiddish = str(Self.dat) + "(trip:)"
        expectError(
            .invalidValue(Self.t3, key: "yiddish", problem: .disallowedCharacter(scalarOffset: 5, scalar: "t"))
        ) {
            try ProjectDictionary.load(
                SourceText(text: W02.projectText([Self.entryLine(yiddish, english: "add(trip:)")]), file: "t.yaml"))
        }
    }

    @Test func rejectsLatinInASecondLabel() {
        let yiddish = str(Self.dat) + "(" + str(Self.dat) + ":Q:)"
        expectError(
            .invalidValue(Self.t3, key: "yiddish", problem: .disallowedCharacter(scalarOffset: 10, scalar: "Q"))
        ) {
            try ProjectDictionary.load(
                SourceText(text: W02.projectText([Self.entryLine(yiddish, english: "add(a:b:)")]), file: "t.yaml"))
        }
    }

    @Test func rejectsLatinInAnInitializerEntry() {
        // The initializer has an empty base name: "(from:)" in Latin letters is still rejected.
        expectError(
            .invalidValue(Self.t3, key: "yiddish", problem: .disallowedCharacter(scalarOffset: 1, scalar: "f"))
        ) {
            try ProjectDictionary.load(
                SourceText(text: W02.projectText([Self.entryLine("(from:)", english: "init(from:)")]), file: "t.yaml"))
        }
    }

    @Test func theErrorNamesTheLocationOfTheOffendingEntry() {
        let text = W02.projectText([
            Self.entryLine(str(Self.dat)),
            Self.entryLine(str(Self.dat) + "x", english: "goods"),
            Self.entryLine("Late", english: "later"),
        ])
        expectError(
            .invalidValue(Loc(file: "t.yaml", line: 4), key: "yiddish", problem: .disallowedCharacter(scalarOffset: 4, scalar: "x"))
        ) {
            try ProjectDictionary.load(SourceText(text: text, file: "t.yaml"))
        }
    }

    @Test func theFileLabelIsTheOneGiven() {
        expectError(
            .invalidValue(Loc(file: "לעקסיקאן.yaml", line: 3), key: "yiddish", problem: .disallowedCharacter(scalarOffset: 0, scalar: "T"))
        ) {
            try ProjectDictionary.load(
                SourceText(text: W02.projectText([Self.entryLine("TripStore")]), file: "לעקסיקאן.yaml"))
        }
    }

    // MARK: Still accepted

    @Test("digits in a Yiddish name stay allowed", arguments: [
        [0x05E4, 0x05D5, 0x05E0, 0x05E7, 0x05D8, 0x33, 0x05D3] as [UInt32],
        [0x05E4, 0x05D5, 0x05E0, 0x05E7, 0x05D8, 0x33],
        [0x05E4, 0x05D5, 0x05E0, 0x05E7, 0x05D8, 0x31, 0x32, 0x33],
        [0x05D0, 0x30, 0x39],
    ])
    func digitsAreAllowed(_ yiddish: [UInt32]) throws {
        let text = W02.projectText([Self.entryLine(str(yiddish))])
        let map = try ProjectDictionary.load(SourceText(text: text, file: "t.yaml"))
        #expect(map.entries.count == 1)
        expectScalars(map.entries[0].yiddish.baseName, yiddish)
    }

    @Test func aNameWithoutLatinLettersStillLoadsWithLabelsAndDigits() throws {
        let text = W02.projectText([
            Self.entryLine("״רייזע־קראם", english: "TripStore"),
            Self.entryLine("צולייגן(רייזע:)", english: "add(trip:)", namespace: "App.TripStore"),
            Self.entryLine("(פון:)", english: "init(from:)", namespace: "App.TripStore"),
            Self.entryLine("אוועקנעמען(_:)", english: "remove(_:)", namespace: "App.TripStore"),
            Self.entryLine("_פריוואט", english: "_private"),
            Self.entryLine("פונקט3ד", english: "point3d"),
        ])
        let map = try ProjectDictionary.load(SourceText(text: text, file: "t.yaml"))
        #expect(map.entries.count == 6)
    }

    @Test func theLockedProjectFixturesStillLoad() throws {
        for name in ["check.yaml", "different-namespaces.yaml"] {
            _ = try ProjectDictionary.load(try W02.source("project/\(name)"))
        }
    }
}
