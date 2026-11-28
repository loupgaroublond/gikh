// W02.7: a canonical entry always wins over a suggested one; a suggested entry that conflicts
// with a canonical entry is reported.
// Plan: docs/w02-test-plan.md section 8. Fixture: Tests/Fixtures/W02/tiers (and /words).

import Testing
import GikhCore

struct ConversionCase: Sendable, CustomTestStringConvertible {
    let input: String
    let text: String
    let issues: [ConversionIssue]
    var testDescription: String { input }
}

private let c = "canonical.yaml"
private let s = "suggested.yaml"

@Suite struct W02_7_TierPrecedence {

    static let time = "צ\u{05F2}\u{05B7}ט"

    // MARK: The tiers fixture

    @Test func conflictsAreReportedInOrder() throws {
        let lexicon = try W02.lexicon("tiers")
        let expected = [
            TierConflict(
                kind: .sameSense, canonical: ref(.canonical, c, 4, "זיצונג", "session"),
                suggested: ref(.suggested, s, 4, "סעסיע", "session")),
            TierConflict(
                kind: .duplicate, canonical: ref(.canonical, c, 5, "דאטן", "data"),
                suggested: ref(.suggested, s, 5, "דאטן", "data")),
            TierConflict(
                kind: .spellingClash, canonical: ref(.canonical, c, 6, Self.time, "time"),
                suggested: ref(.suggested, s, 6, "צייט", "hour")),
            TierConflict(
                kind: .spellingClash, canonical: ref(.canonical, c, 4, "זיצונג", "session"),
                suggested: ref(.suggested, s, 9, "זאך", "thing")),
        ]
        #expect(lexicon.conflicts.map { fp($0) } == expected.map { fp($0) })
    }

    @Test func entriesAreCanonicalThenSurvivingSuggested() throws {
        let lexicon = try W02.lexicon("tiers")
        let expected = [
            lexEntry(.canonical, 4, "זיצונג", "session"),
            lexEntry(.canonical, 5, "דאטן", "data"),
            lexEntry(.canonical, 6, Self.time, "time", variants: ["צייט"]),
            lexEntry(.canonical, 7, "שטעלן", "set", sense: "assign"),
            lexEntry(.suggested, 7, "סכום", "set", sense: "collection"),
            lexEntry(.suggested, 8, "שטאפל", "stack"),
        ]
        #expect(lexicon.entries.map { fp($0) } == expected.map { fp($0) })
    }

    @Test func canonicalWinsInLookups() throws {
        let lexicon = try W02.lexicon("tiers")
        #expect(lexicon.entries(english: "session").map { fp($0) } == [fp(lexEntry(.canonical, 4, "זיצונג", "session"))])
        #expect(lexicon.entries(english: "data").map { fp($0) } == [fp(lexEntry(.canonical, 5, "דאטן", "data"))])
        #expect(lexicon.entries(english: "hour").isEmpty)
        #expect(lexicon.entries(english: "thing").isEmpty)
        #expect(lexicon.entries(yiddish: "סעסיע").isEmpty)
        #expect(lexicon.entries(yiddish: "זאך").isEmpty)
        #expect(lexicon.containsWord("זיצונג"))
        #expect(lexicon.containsWord("שטאפל"), "a surviving suggested word counts")
        #expect(lexicon.containsWord("סכום"))
        #expect(!lexicon.containsWord("סעסיע"), "a dropped suggested word does not count")
        #expect(!lexicon.containsWord("זאך"))
        #expect(!lexicon.containsWord("צייט"), "the dropped entry's yiddish does not count, and a variant is not a word")
        #expect(lexicon.officialSpelling(ofVariant: "זיצונג") == nil, "a dropped entry's variant is not recorded")
        #expect(lexicon.officialSpelling(ofVariant: "צייט").map { scalars($0) } == scalars(Self.time))
    }

    static let conversionCases: [ConversionCase] = [
        ConversionCase(input: "session", text: "זיצונג", issues: []),
        ConversionCase(input: "data", text: "דאטן", issues: []),
        ConversionCase(input: "time", text: "צ\u{05F2}\u{05B7}ט", issues: []),
        ConversionCase(input: "hour", text: "hour", issues: [.untranslated(word: "hour")]),
        ConversionCase(input: "thing", text: "thing", issues: [.untranslated(word: "thing")]),
        ConversionCase(input: "stack", text: "שטאפל", issues: []),
        ConversionCase(
            input: "set", text: "set",
            issues: [
                .ambiguous(
                    word: "set",
                    candidates: [
                        ref(.canonical, c, 7, "שטעלן", "set", "assign"),
                        ref(.suggested, s, 7, "סכום", "set", "collection"),
                    ])
            ]),
        ConversionCase(input: "sessionData", text: "זיצונג־דאטן", issues: []),
        ConversionCase(input: "hourStack", text: "hour־שטאפל", issues: [.untranslated(word: "hour")]),
    ]

    @Test("NameConverter.toYiddish on the tiers fixture", arguments: conversionCases)
    func toYiddishFollowsPrecedence(_ cs: ConversionCase) throws {
        let converter = NameConverter(lexicon: try W02.lexicon("tiers"))
        #expect(fp(converter.toYiddish(cs.input)) == fp(NameConversion(text: cs.text, issues: cs.issues)))
    }

    static let toEnglishCases: [ConversionCase] = [
        ConversionCase(input: "סעסיע", text: "סעסיע", issues: [.untranslated(word: "סעסיע")]),
        ConversionCase(input: "זאך", text: "זאך", issues: [.untranslated(word: "זאך")]),
        ConversionCase(input: "צייט", text: "צייט", issues: [.untranslated(word: "צייט")]),
        ConversionCase(input: "זיצונג", text: "session", issues: []),
        ConversionCase(input: "דאטן", text: "data", issues: []),
        ConversionCase(input: "שטאפל", text: "stack", issues: []),
        ConversionCase(input: "סכום", text: "set", issues: []),
        ConversionCase(input: "שטעלן", text: "set", issues: []),
    ]

    @Test("NameConverter.toEnglish on the tiers fixture", arguments: toEnglishCases)
    func toEnglishFollowsPrecedence(_ cs: ConversionCase) throws {
        let converter = NameConverter(lexicon: try W02.lexicon("tiers"))
        #expect(fp(converter.toEnglish(cs.input)) == fp(NameConversion(text: cs.text, issues: cs.issues)))
    }

    // MARK: Other fixtures and inline cases

    @Test func theWordsFixtureHasNoConflicts() throws {
        let lexicon = try W02.lexicon("words")
        #expect(lexicon.conflicts.isEmpty)
        // פון serves both `from` and `of`, both canonical: not a conflict.
        #expect(lexicon.entries(yiddish: "פון").count == 2)
    }

    @Test func sameYiddishForAnotherEnglishWordIsNotAConflict() throws {
        let lexicon = try loadBoth(
            ["{yiddish: פון, english: from, note: n}"], ["{yiddish: פון, english: of, note: n}"])
        #expect(lexicon.conflicts.isEmpty)
        #expect(
            lexicon.entries.map { fp($0) }
                == [fp(lexEntry(.canonical, 4, "פון", "from", note: "n")), fp(lexEntry(.suggested, 4, "פון", "of", note: "n"))])
    }

    @Test func aSuggestedEntryForAnUnusedWordSurvives() throws {
        let lexicon = try loadBoth(
            ["{yiddish: דאטן, english: data, note: n}"], ["{yiddish: זיצונג, english: session, note: n}"])
        #expect(lexicon.conflicts.isEmpty)
        #expect(lexicon.entries.count == 2)
        #expect(lexicon.entries[0].tier == .canonical)
        #expect(lexicon.entries[1].tier == .suggested)
    }

    @Test func spellingClashCases() throws {
        // (1) S's yiddish is one of C's variants.
        var lexicon = try loadBoth(
            ["{yiddish: זיצונג, english: session, note: n, variants: [סעסיע]}"],
            ["{yiddish: סעסיע, english: hour, note: n}"])
        #expect(
            lexicon.conflicts.map { fp($0) } == [
                fp(TierConflict(
                    kind: .spellingClash, canonical: ref(.canonical, c, 4, "זיצונג", "session"),
                    suggested: ref(.suggested, s, 4, "סעסיע", "hour")))
            ])
        #expect(lexicon.entries.map(\.tier) == [.canonical])

        // (2) C's yiddish is one of S's variants.
        lexicon = try loadBoth(
            ["{yiddish: זיצונג, english: session, note: n}"],
            ["{yiddish: סעסיע, english: hour, note: n, variants: [זיצונג]}"])
        #expect(
            lexicon.conflicts.map { fp($0) } == [
                fp(TierConflict(
                    kind: .spellingClash, canonical: ref(.canonical, c, 4, "זיצונג", "session"),
                    suggested: ref(.suggested, s, 4, "סעסיע", "hour")))
            ])
        #expect(lexicon.entries.map(\.tier) == [.canonical])

        // (3) different yiddish, one shared variant.
        lexicon = try loadBoth(
            ["{yiddish: זיצונג, english: session, note: n, variants: [זיצנג]}"],
            ["{yiddish: סעסיע, english: hour, note: n, variants: [זיצנג]}"])
        #expect(
            lexicon.conflicts.map { fp($0) } == [
                fp(TierConflict(
                    kind: .spellingClash, canonical: ref(.canonical, c, 4, "זיצונג", "session"),
                    suggested: ref(.suggested, s, 4, "סעסיע", "hour")))
            ])
        #expect(lexicon.entries.map(\.tier) == [.canonical])

        // (4) the same yiddish and the same shared variant, for different English words: no clash.
        lexicon = try loadBoth(
            ["{yiddish: פון, english: from, note: n, variants: [פ\u{05BF}ון]}"],
            ["{yiddish: פון, english: of, note: n, variants: [פ\u{05BF}ון]}"])
        #expect(lexicon.conflicts.isEmpty)
        #expect(lexicon.entries.map(\.tier) == [.canonical, .suggested])
    }

    @Test func senseKeyCases() throws {
        // An entry without `sense` claims every meaning of its English word.
        var lexicon = try loadBoth(
            ["{yiddish: שטעלן, english: set, note: n}"],
            ["{yiddish: סכום, english: set, sense: collection, note: n}"])
        #expect(
            lexicon.conflicts.map { fp($0) } == [
                fp(TierConflict(
                    kind: .sameSense, canonical: ref(.canonical, c, 4, "שטעלן", "set"),
                    suggested: ref(.suggested, s, 4, "סכום", "set", "collection")))
            ])
        #expect(lexicon.entries.map(\.tier) == [.canonical])

        // Two different sense tags do not conflict.
        lexicon = try loadBoth(
            ["{yiddish: שטעלן, english: set, sense: assign, note: n}"],
            ["{yiddish: סכום, english: set, sense: collection, note: n}"])
        #expect(lexicon.conflicts.isEmpty)
        #expect(lexicon.entries.map(\.tier) == [.canonical, .suggested])

        // Yiddish-only entries conflict when their sense tags are equal.
        lexicon = try loadBoth(
            ["{yiddish: מאדול, sense: m, note: n}"], ["{yiddish: מאדולע, sense: m, note: n}"])
        #expect(
            lexicon.conflicts.map { fp($0) } == [
                fp(TierConflict(
                    kind: .sameSense, canonical: ref(.canonical, c, 4, "מאדול", nil, "m"),
                    suggested: ref(.suggested, s, 4, "מאדולע", nil, "m")))
            ])
        #expect(lexicon.entries.map(\.tier) == [.canonical])

        // Same sense and same yiddish: a duplicate.
        lexicon = try loadBoth(
            ["{yiddish: מאדול, sense: m, note: n}"], ["{yiddish: מאדול, sense: m, note: n}"])
        #expect(lexicon.conflicts.map(\.kind) == [.duplicate])
        #expect(lexicon.entries.map(\.tier) == [.canonical])
    }

    @Test func atMostOneConflictPerPairAndSameSenseComesFirst() throws {
        // Same sense AND a spelling clash: one conflict, of kind sameSense.
        let lexicon = try loadBoth(
            ["{yiddish: זיצונג, english: session, note: n, variants: [סעסיע]}"],
            ["{yiddish: סעסיע, english: session, note: n}"])
        #expect(lexicon.conflicts.count == 1)
        #expect(lexicon.conflicts.map(\.kind) == [.sameSense])
        // Same sense and the same yiddish AND an extra variant clash: one conflict, a duplicate.
        let duplicate = try loadBoth(
            ["{yiddish: זיצונג, english: session, note: n}"],
            ["{yiddish: זיצונג, english: session, note: n, variants: [זיצנג]}"])
        #expect(duplicate.conflicts.map(\.kind) == [.duplicate])
    }

    @Test func oneSuggestedEntryWithTwoConflictsIsDroppedOnceAndReportedTwice() throws {
        let lexicon = try loadBoth(
            [
                "{yiddish: זיצונג, english: session, note: n}",
                "{yiddish: דאטן, english: data, note: n}",
                "{yiddish: נעץ, english: net, note: n}",
            ],
            [
                "{yiddish: רייזע, english: trip, note: n}",
                "{yiddish: סעסיע, english: session, note: n, variants: [דאטן]}",
                "{yiddish: שטאפל, english: stack, note: n}",
            ])
        let suggestedRef = ref(.suggested, s, 5, "סעסיע", "session")
        #expect(
            lexicon.conflicts.map { fp($0) } == [
                fp(TierConflict(kind: .sameSense, canonical: ref(.canonical, c, 4, "זיצונג", "session"), suggested: suggestedRef)),
                fp(TierConflict(kind: .spellingClash, canonical: ref(.canonical, c, 5, "דאטן", "data"), suggested: suggestedRef)),
            ])
        // Survivors keep file order: three canonical entries, then the suggested at lines 4 and 6.
        #expect(lexicon.entries.map { fp($0.location) } == ["canonical.yaml:4", "canonical.yaml:5", "canonical.yaml:6", "suggested.yaml:4", "suggested.yaml:6"])
    }

    @Test func conflictsAreOrderedBySuggestedPositionThenCanonicalPosition() throws {
        let lexicon = try loadBoth(
            [
                "{yiddish: זיצונג, english: session, note: n}",
                "{yiddish: דאטן, english: data, note: n, variants: [רייזע]}",
            ],
            [
                "{yiddish: רייזע, english: trip, note: n}",
                "{yiddish: סעסיע, english: session, note: n}",
            ])
        #expect(
            lexicon.conflicts.map { fp($0) } == [
                fp(TierConflict(
                    kind: .spellingClash, canonical: ref(.canonical, c, 5, "דאטן", "data"),
                    suggested: ref(.suggested, s, 4, "רייזע", "trip"))),
                fp(TierConflict(
                    kind: .sameSense, canonical: ref(.canonical, c, 4, "זיצונג", "session"),
                    suggested: ref(.suggested, s, 5, "סעסיע", "session"))),
            ])
        #expect(lexicon.entries.map(\.tier) == [.canonical, .canonical])
    }

    @Test func candidatesNeverConflictAndAreNeverUsed() throws {
        let candidate =
            "{yiddish: סעסיע, english: session, note: n, origin: germanic, register: common, etymology: e}"
        let lexicon = try Lexicon.load(
            canonical: SourceText(text: W02.tierText(.canonical, ["{yiddish: זיצונג, english: session, note: n}"]), file: c),
            suggested: SourceText(text: W02.tierText(.suggested, []), file: s),
            candidates: SourceText(text: W02.tierText(.candidates, [candidate]), file: "candidates.yaml"))
        #expect(lexicon.conflicts.isEmpty)
        #expect(lexicon.candidates.count == 1)
        #expect(lexicon.entries.map { fp($0) } == [fp(lexEntry(.canonical, 4, "זיצונג", "session", note: "n"))])
        #expect(!lexicon.containsWord("סעסיע"))
        #expect(lexicon.entries(yiddish: "סעסיע").isEmpty)
        let converter = NameConverter(lexicon: lexicon)
        #expect(fp(converter.toEnglish("סעסיע")) == fp(NameConversion(text: "סעסיע", issues: [.untranslated(word: "סעסיע")])))
    }
}
