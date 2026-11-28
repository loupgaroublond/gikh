// W02.13 (task 0028, review finding S5): the design reserves the internal gershayim ״ for
// acronyms written in capitals (ור״ל for URL); an ordinary lower-case word is written without
// it (the lower-case acronym pattern drops it: url is ורל). A canonical or suggested entry whose
// `english` is a lower-case word and whose `yiddish` contains ״ is therefore rejected, with
//
//   invalidValue(<entry line>, key: "yiddish", problem: .disallowedCharacter(scalarOffset:, scalar: ״))
//
// at the 0-based scalar offset of the first ״ in `yiddish` (the existing error for a ״ the
// format does not allow). An acronym entry (two or more capitals) with ״ still loads, and so do
// a lower-case word without ״ and an entry without `english`.
//
// Checked before writing: no existing locked test or real entry pairs a lower-case `english`
// with a ״ in `yiddish` (the real lexicon's only ״ entry is ור״ל for URL; ורל for url has none).

import Testing
import GikhCore

struct GershayimCase: Sendable, CustomTestStringConvertible {
    let note: String
    let yiddish: [UInt32]
    let english: String
    /// The 0-based scalar offset of the first ״.
    let offset: Int
    var testDescription: String { note }
}

@Suite struct W02_13_GershayimInLowercaseWord {

    private static let c4 = Loc(file: "t.yaml", line: 4)
    private static let roles: [Tier] = [.canonical, .suggested]

    // ו ר ל
    private static let wrl: [UInt32] = [0x05D5, 0x05E8, 0x05DC]

    static let rejected: [GershayimCase] = [
        GershayimCase(note: "url with the gershayim", yiddish: [0x05D5, 0x05E8, 0x05F4, 0x05DC], english: "url", offset: 2),
        GershayimCase(note: "a one-word lower-case entry", yiddish: [0x05D3, 0x05D0, 0x05F4, 0x05D8, 0x05DF], english: "data", offset: 2),
        GershayimCase(note: "a one-letter lower-case word", yiddish: [0x05D0, 0x05F4, 0x05D1], english: "a", offset: 1),
        GershayimCase(note: "after a pointed letter", yiddish: [0x05D0, 0x05B7, 0x05F4, 0x05D1], english: "word", offset: 2),
        GershayimCase(note: "the first gershayim is reported", yiddish: [0x05D0, 0x05F4, 0x05D1, 0x05F4, 0x05D2], english: "word", offset: 1),
        GershayimCase(note: "a lower-case word that spells an acronym", yiddish: [0x05D4, 0x05D8, 0x05D8, 0x05E4, 0x05F4, 0x05E1], english: "https", offset: 4),
    ]

    private static func entry(_ yiddish: String, english: String?, extra: String = "") -> String {
        var fields = ["yiddish: \"\(yiddish)\""]
        if let english { fields.append("english: \(english)") }
        fields.append("note: placeholder")
        if !extra.isEmpty { fields.append(extra) }
        return "{" + fields.joined(separator: ", ") + "}"
    }

    @Test("a lower-case english word with a gershayim in its yiddish is rejected", arguments: rejected, roles)
    func rejectsGershayimInALowercaseWord(_ c: GershayimCase, _ role: Tier) {
        let text = W02.tierText(role, [Self.entry(str(c.yiddish), english: c.english)])
        expectError(
            .invalidValue(Self.c4, key: "yiddish", problem: .disallowedCharacter(scalarOffset: c.offset, scalar: "\u{05F4}"))
        ) {
            try W02.load(role, text)
        }
    }

    @Test func aKeywordEntryWithAGershayimIsRejectedToo() {
        let text = W02.tierText(.canonical, [Self.entry(str(0x05D0, 0x05F4, 0x05D1), english: "func", extra: "keyword: true")])
        expectError(
            .invalidValue(Self.c4, key: "yiddish", problem: .disallowedCharacter(scalarOffset: 1, scalar: "\u{05F4}"))
        ) {
            try W02.load(.canonical, text)
        }
    }

    @Test func theErrorNamesTheLocationOfTheOffendingEntry() {
        let text = W02.tierText(.suggested, [
            Self.entry(str(0x05D3, 0x05D0, 0x05D8, 0x05DF), english: "data"),
            Self.entry(str(0x05D5, 0x05E8, 0x05F4, 0x05DC), english: "url"),
        ])
        expectError(
            .invalidValue(Loc(file: "t.yaml", line: 5), key: "yiddish", problem: .disallowedCharacter(scalarOffset: 2, scalar: "\u{05F4}"))
        ) {
            try W02.load(.suggested, text)
        }
    }

    // MARK: Still accepted

    @Test("an acronym entry with a gershayim still loads", arguments: [
        ([0x05D5, 0x05E8, 0x05F4, 0x05DC] as [UInt32], "URL"),
        ([0x05D4, 0x05D8, 0x05D8, 0x05E4, 0x05F4, 0x05E1], "HTTPS"),
        ([0x05D0, 0x05F4, 0x05D1], "AB"),
    ], roles)
    func acronymLoads(_ pair: ([UInt32], String), _ role: Tier) throws {
        let lexicon = try W02.load(role, W02.tierText(role, [Self.entry(str(pair.0), english: pair.1)]))
        #expect(lexicon.entries.count == 1)
        expectScalars(lexicon.entries[0].yiddish, pair.0)
        #expect(lexicon.entries[0].english == pair.1)
        #expect(lexicon.entries[0].casing == .acronym)
    }

    @Test("a lower-case word without a gershayim still loads", arguments: roles)
    func lowercaseWithoutGershayimLoads(_ role: Tier) throws {
        let lexicon = try W02.load(role, W02.tierText(role, [Self.entry(str(Self.wrl), english: "url")]))
        #expect(lexicon.entries.count == 1)
        expectScalars(lexicon.entries[0].yiddish, Self.wrl)
        #expect(lexicon.entries[0].casing == .word)
    }

    @Test("a yiddish-only entry (no english) with a gershayim is not covered by the rule", arguments: roles)
    func yiddishOnlyEntryIsUnaffected(_ role: Tier) throws {
        let text = W02.tierText(role, ["{yiddish: \"\(str(0x05D0, 0x05F4, 0x05D1))\", sense: placeholder-sense, note: placeholder}"])
        let lexicon = try W02.load(role, text)
        #expect(lexicon.entries.count == 1)
    }

    @Test func theRealLexiconStillLoads() throws {
        let root = W02.fixturesDirectory.appending(path: "../../../lexicon").standardizedFileURL
        let lexicon = try Lexicon.load(directory: root)
        #expect(lexicon.entries.contains { $0.english == "URL" && $0.yiddish.unicodeScalars.contains("\u{05F4}") })
        #expect(lexicon.entries.contains { $0.english == "url" && !$0.yiddish.unicodeScalars.contains("\u{05F4}") })
        #expect(lexicon.conflicts.isEmpty)
    }
}
