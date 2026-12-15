// W02.0: lexicon loading and validation (supports W02.5 to W02.8): the main fixture lexicon,
// the loader's file-level, entry-level, cross-entry and candidate rules, and error precedence.
// Plan: docs/w02-test-plan.md sections 1.1 and 9; format: docs/lexicon-format.md section 6.
//
// YAML text in this file spells pointed letters and invisible characters as YAML escapes
// (backslash, u, four hex digits) inside double-quoted scalars, so the bytes are unambiguous.

import Foundation
import Testing
import GikhCore

struct LoadErrorCase: Sendable, CustomTestStringConvertible {
    let note: String
    let role: Tier
    let text: String
    let expected: GikhError
    var testDescription: String { "\(role.rawValue): \(note)" }
}

private let c4 = Loc(file: "t.yaml", line: 4)

/// `{yiddish: ..., english: ..., ...}`: a flow-style entry. `nil` leaves a key out.
private func entry(
    yiddish: String? = "דאטן", english: String? = "data", sense: String? = nil, note: String? = "n",
    extra: String = ""
) -> String {
    var parts: [String] = []
    if let yiddish { parts.append("yiddish: \(yiddish)") }
    if let english { parts.append("english: \(english)") }
    if let sense { parts.append("sense: \(sense)") }
    if let note { parts.append("note: \(note)") }
    if !extra.isEmpty { parts.append(extra) }
    return "{" + parts.joined(separator: ", ") + "}"
}

private func candidate(
    yiddish: String = "קראם", english: String? = "store", note: String? = "n", origin: String? = "germanic",
    register: String? = "common", etymology: String? = "e", extra: String = ""
) -> String {
    var parts: [String] = ["yiddish: \(yiddish)"]
    if let english { parts.append("english: \(english)") }
    if let note { parts.append("note: \(note)") }
    if let origin { parts.append("origin: \(origin)") }
    if let register { parts.append("register: \(register)") }
    if let etymology { parts.append("etymology: \(etymology)") }
    if !extra.isEmpty { parts.append(extra) }
    return "{" + parts.joined(separator: ", ") + "}"
}

private func canonicalWith(_ entries: [String]) -> String { W02.tierText(.canonical, entries) }

private let func_ = "\u{05E4}\u{05BF}ונקציע"
private let time = "צ\u{05F2}\u{05B7}ט"
private let week = "\u{05F0}\u{05D0}\u{05B8}ך"

@Suite struct W02_0_LexiconLoading {

    // MARK: The main fixture lexicon (plan 1.1)

    @Test func theWordsFixtureLoadsAsSpecified() throws {
        let lexicon = try W02.lexicon("words")
        #expect(lexicon.conflicts.isEmpty)
        #expect(lexicon.entries.count == 27)
        let expected: [LexiconEntry] = [
            lexEntry(.canonical, 4, "דאטן", "data"),
            lexEntry(.canonical, 5, "זיצונג", "session"),
            lexEntry(.canonical, 6, "נעץ", "net"),
            lexEntry(.canonical, 7, "איז", "is"),
            lexEntry(.canonical, 8, "ליידיק", "empty"),
            lexEntry(.canonical, 9, "באזע", "base"),
            lexEntry(.canonical, 10, "בלויז", "only"),
            lexEntry(.canonical, 11, "נאוויגאציע", "navigation"),
            lexEntry(.canonical, 12, "שטאפל", "stack"),
            lexEntry(.canonical, 13, "שפייכלער", "storage"),
            lexEntry(.canonical, 14, "באניצער", "user"),
            lexEntry(.canonical, 15, "נאמען", "name"),
            lexEntry(.canonical, 16, "קאדירט", "encoded"),
            lexEntry(.canonical, 17, "פונקט", "point"),
            lexEntry(.canonical, 18, "ד", "d"),
            lexEntry(.canonical, 19, func_, "func", keyword: true, variants: ["פונקציע"]),
            lexEntry(.canonical, 20, time, "time", variants: ["צייט", "ציי\u{05B7}ט", "צ\u{05F2}ט"]),
            lexEntry(.canonical, 21, week, "week", variants: ["וו\u{05D0}\u{05B8}ך"]),
            lexEntry(.canonical, 22, "פון", "from"),
            lexEntry(.canonical, 23, "פון", "of"),
            lexEntry(.canonical, 24, "שטעלן", "set", sense: "assign"),
            lexEntry(.canonical, 25, "סכום", "set", sense: "collection"),
            lexEntry(.canonical, 26, "מאדול", nil, sense: "placeholder-module", note: "placeholder Yiddish-only entry"),
            lexEntry(.suggested, 4, "ור״ל", "URL"),
            lexEntry(.suggested, 5, "ורל", "url"),
            lexEntry(.suggested, 6, "הטטפ״ס", "HTTPS"),
            lexEntry(.suggested, 7, "רייזע", "trip"),
        ]
        #expect(lexicon.entries.map { fp($0) } == expected.map { fp($0) })
        // Each entry, as a reference.
        #expect(fp(lexicon.entries[0].reference) == fp(ref(.canonical, "canonical.yaml", 4, "דאטן", "data")))
        #expect(
            fp(lexicon.entries[20].reference) == fp(ref(.canonical, "canonical.yaml", 24, "שטעלן", "set", "assign")))
        #expect(fp(lexicon.entries[22].reference) == fp(ref(.canonical, "canonical.yaml", 26, "מאדול", nil, "placeholder-module")))
        #expect(fp(lexicon.entries[23].reference) == fp(ref(.suggested, "suggested.yaml", 4, "ור״ל", "URL")))
    }

    @Test func theWordsFixtureCandidate() throws {
        let lexicon = try W02.lexicon("words")
        let expected = CandidateEntry(
            location: Loc(file: "candidates.yaml", line: 4), yiddish: "קראם", english: "store", sense: nil,
            note: "placeholder", origin: .germanic, register: "common", etymology: "placeholder",
            alternatives: ["געשע\u{05E4}\u{05BF}ט"])
        #expect(lexicon.candidates.map { fp($0) } == [fp(expected)])
        #expect(lexicon.candidates[0].origin == .germanic)
        #expect(lexicon.candidates[0].register == "common")
    }

    @Test func theWordsFixtureQueries() throws {
        let lexicon = try W02.lexicon("words")
        // Keywords (dictionary 1).
        let keyword = DictionaryEntry(
            dictionary: .keywords, namespace: .keywords,
            english: Signature(baseName: "func", argumentLabels: nil),
            yiddish: Signature(baseName: func_, argumentLabels: nil),
            location: Loc(file: "canonical.yaml", line: 19))
        #expect(lexicon.keywordEntries.map { fp($0) } == [fp(keyword)])
        // Variants.
        #expect(lexicon.officialSpelling(ofVariant: "צייט").map { scalars($0) } == scalars(time))
        #expect(lexicon.officialSpelling(ofVariant: "ציי\u{05B7}ט").map { scalars($0) } == scalars(time))
        #expect(lexicon.officialSpelling(ofVariant: "צ\u{05F2}ט").map { scalars($0) } == scalars(time))
        #expect(lexicon.officialSpelling(ofVariant: "פונקציע").map { scalars($0) } == scalars(func_))
        #expect(lexicon.officialSpelling(ofVariant: "וו\u{05D0}\u{05B8}ך").map { scalars($0) } == scalars(week))
        #expect(lexicon.officialSpelling(ofVariant: "דאטן") == nil)
        #expect(lexicon.officialSpelling(ofVariant: time) == nil, "an official spelling is not a variant")
        // containsWord.
        #expect(!lexicon.containsWord("קראם"), "candidates do not count")
        #expect(lexicon.containsWord("רייזע"), "suggested entries count")
        #expect(lexicon.containsWord("דאטן"))
        #expect(lexicon.containsWord(func_))
        #expect(!lexicon.containsWord("פונקציע"), "variants do not count")
        #expect(lexicon.containsWord("מאדול"), "Yiddish-only entries count")
        #expect(lexicon.containsWord("ור״ל"))
        #expect(!lexicon.containsWord(""))
        // Lookups.
        #expect(lexicon.entries(english: "set").count == 2)
        #expect(lexicon.entries(yiddish: "פון").count == 2)
        #expect(lexicon.entries(english: "Data").isEmpty, "english lookup is case-sensitive")
        #expect(lexicon.entries(english: "store").isEmpty, "candidates are not looked up")
        #expect(lexicon.entries(english: "URL").map { fp($0) } == [fp(lexEntry(.suggested, 4, "ור״ל", "URL"))])
        #expect(lexicon.entries(english: "URL")[0].casing == .acronym)
        #expect(lexicon.entries(english: "url")[0].casing == .word)
        #expect(lexicon.entries(english: "data")[0].casing == .word)
        #expect(lexicon.entries(yiddish: "מאדול")[0].casing == nil)
        #expect(lexicon.entries(english: "HTTPS")[0].casing == .acronym)
    }

    @Test func loadingFromADirectoryGivesTheSameLexicon() throws {
        let lexicon = try Lexicon.load(directory: W02.fixtureURL("words"))
        #expect(lexicon.entries.count == 27)
        #expect(lexicon.candidates.count == 1)
        #expect(lexicon.conflicts.isEmpty)
        #expect(lexicon.entries[0].location.file.hasSuffix("canonical.yaml"))
        #expect(lexicon.entries[23].location.file.hasSuffix("suggested.yaml"))
        #expect(lexicon.entries[0].location.line == 4)
        #expect(lexicon.entries[23].location.line == 4)
        #expect(lexicon.candidates[0].location.file.hasSuffix("candidates.yaml"))
        let fromTexts = try W02.lexicon("words")
        #expect(lexicon.entries.map { $0.yiddish }.map { scalars($0) } == fromTexts.entries.map { scalars($0.yiddish) })
    }

    @Test func aMissingFileInTheDirectoryIsReported() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "gikh-w02-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        func write(_ name: String, _ tier: Tier) throws {
            let text = "format: 1\ntier: \(tier.rawValue)\nentries: []\n"
            try text.write(to: directory.appending(path: name), atomically: true, encoding: .utf8)
        }
        func expectUnreadable(_ name: String) {
            let error = thrownError { try Lexicon.load(directory: directory) }
            guard case .fileUnreadable(let path)? = error else {
                Issue.record("expected fileUnreadable(\(name)), got \(String(describing: error))")
                return
            }
            let url = URL(fileURLWithPath: path)
            #expect(url.lastPathComponent == name)
            #expect(
                url.deletingLastPathComponent().resolvingSymlinksInPath().path
                    == directory.resolvingSymlinksInPath().path)
        }
        expectUnreadable("canonical.yaml")
        try write("canonical.yaml", .canonical)
        expectUnreadable("suggested.yaml")
        try write("suggested.yaml", .suggested)
        expectUnreadable("candidates.yaml")
        try write("candidates.yaml", .candidates)
        let lexicon = try Lexicon.load(directory: directory)
        #expect(lexicon.entries.isEmpty)
        #expect(lexicon.candidates.isEmpty)
    }

    // MARK: File level

    static let fileLevelErrors: [LoadErrorCase] = [
        LoadErrorCase(note: "empty file", role: .canonical, text: "", expected: .notAMapping(Loc(file: "t.yaml", line: 1))),
        LoadErrorCase(note: "a list at the top", role: .canonical, text: "- a", expected: .notAMapping(Loc(file: "t.yaml", line: 1))),
        LoadErrorCase(note: "a scalar at the top", role: .canonical, text: "just text\n", expected: .notAMapping(Loc(file: "t.yaml", line: 1))),
        LoadErrorCase(
            note: "extra top-level key", role: .canonical,
            text: "format: 1\ntier: canonical\nentries: []\nextra: 1\n",
            expected: .unknownKey(Loc(file: "t.yaml", line: 4), key: "extra")),
        LoadErrorCase(
            note: "an unknown key is reported before the format", role: .canonical,
            text: "extra: 1\nformat: 2\ntier: canonical\nentries: []\n",
            expected: .unknownKey(Loc(file: "t.yaml", line: 1), key: "extra")),
        LoadErrorCase(
            note: "no format", role: .canonical, text: "tier: canonical\nentries: []\n",
            expected: .unsupportedFormat(file: "t.yaml", found: nil)),
        LoadErrorCase(
            note: "format 2", role: .canonical, text: "format: 2\ntier: canonical\nentries: []\n",
            expected: .unsupportedFormat(file: "t.yaml", found: "2")),
        LoadErrorCase(
            note: "format is checked before tier", role: .canonical, text: "format: 2\ntier: suggested\nentries: []\n",
            expected: .unsupportedFormat(file: "t.yaml", found: "2")),
        LoadErrorCase(
            note: "tier suggested given as canonical", role: .canonical, text: "format: 1\ntier: suggested\nentries: []\n",
            expected: .tierMismatch(file: "t.yaml", expected: .canonical, found: "suggested")),
        LoadErrorCase(
            note: "no tier", role: .canonical, text: "format: 1\nentries: []\n",
            expected: .tierMismatch(file: "t.yaml", expected: .canonical, found: nil)),
        LoadErrorCase(
            note: "unknown tier", role: .canonical, text: "format: 1\ntier: nonsense\nentries: []\n",
            expected: .tierMismatch(file: "t.yaml", expected: .canonical, found: "nonsense")),
        LoadErrorCase(
            note: "tier canonical given as suggested", role: .suggested, text: "format: 1\ntier: canonical\nentries: []\n",
            expected: .tierMismatch(file: "t.yaml", expected: .suggested, found: "canonical")),
        LoadErrorCase(
            note: "tier suggested given as candidates", role: .candidates, text: "format: 1\ntier: suggested\nentries: []\n",
            expected: .tierMismatch(file: "t.yaml", expected: .candidates, found: "suggested")),
        LoadErrorCase(
            note: "no entries", role: .canonical, text: "format: 1\ntier: canonical\n",
            expected: .missingKey(Loc(file: "t.yaml", line: 1), key: "entries")),
        LoadErrorCase(
            note: "entries is a scalar", role: .canonical, text: "format: 1\ntier: canonical\nentries: x\n",
            expected: .wrongType(Loc(file: "t.yaml", line: 3), key: "entries", expected: .list)),
        LoadErrorCase(
            note: "entries is empty", role: .canonical, text: "format: 1\ntier: canonical\nentries:\n",
            expected: .wrongType(Loc(file: "t.yaml", line: 3), key: "entries", expected: .list)),
        LoadErrorCase(
            note: "entries is a mapping", role: .canonical, text: "format: 1\ntier: canonical\nentries: {a: b}\n",
            expected: .wrongType(Loc(file: "t.yaml", line: 3), key: "entries", expected: .list)),
        LoadErrorCase(
            note: "an item is a scalar", role: .canonical, text: "format: 1\ntier: canonical\nentries:\n  - x\n",
            expected: .notAMapping(Loc(file: "t.yaml", line: 4))),
        LoadErrorCase(
            note: "an item is a list, second entry", role: .canonical,
            text: canonicalWith([entry(), "[a, b]"]), expected: .notAMapping(Loc(file: "t.yaml", line: 5))),
    ]

    @Test("file-level rules", arguments: fileLevelErrors)
    func fileLevel(_ c: LoadErrorCase) {
        expectError(c.expected) { try W02.load(c.role, c.text) }
    }

    @Test func yamlSyntaxErrorsAreReported() {
        let text = "format: 1\ntier: canonical\nentries: ["
        let error = thrownError { try W02.load(.canonical, text) }
        guard case .yamlSyntax(let file, _, _)? = error else {
            Issue.record("expected yamlSyntax, got \(String(describing: error))")
            return
        }
        #expect(file == "t.yaml")
        // The same in the other tiers.
        for role in [Tier.suggested, .candidates] {
            let other = thrownError { try W02.load(role, "format: 1\ntier: \(role.rawValue)\nentries: [") }
            guard case .yamlSyntax? = other else {
                Issue.record("expected yamlSyntax for \(role), got \(String(describing: other))")
                continue
            }
        }
    }

    // MARK: One entry on line 4

    static let entryErrors: [LoadErrorCase] = {
        func e(_ note: String, _ entry: String, _ expected: GikhError) -> LoadErrorCase {
            LoadErrorCase(note: note, role: .canonical, text: canonicalWith([entry]), expected: expected)
        }
        func problem(_ key: String, _ p: ValueProblem) -> GikhError { .invalidValue(c4, key: key, problem: p) }
        func stored(_ v: UInt32...) -> String { str(v) }
        return [
            e("unknown key", entry(extra: "colour: x"), .unknownKey(c4, key: "colour")),
            e("candidate-only key in a canonical entry", entry(extra: "origin: germanic"), .unknownKey(c4, key: "origin")),
            e("missing yiddish", entry(yiddish: nil), .missingKey(c4, key: "yiddish")),
            e("missing english", entry(english: nil), .missingKey(c4, key: "english")),
            e("missing english and sense", "{yiddish: מאדול, note: n}", .missingKey(c4, key: "english")),
            e("missing note", entry(note: nil), .missingKey(c4, key: "note")),
            e("yiddish is a list", entry(yiddish: "[דאטן]"), .wrongType(c4, key: "yiddish", expected: .string)),
            e("english is a list", entry(english: "[data]"), .wrongType(c4, key: "english", expected: .string)),
            e("note is a mapping", entry(note: "{a: b}"), .wrongType(c4, key: "note", expected: .string)),
            e("yiddish is empty", entry(yiddish: #""""#), problem("yiddish", .empty)),
            e("yiddish is only spaces", entry(yiddish: #""   ""#), problem("yiddish", .empty)),
            // Y2: stored form.
            e(
                "yiddish in presentation form", entry(yiddish: #""\uFB2E\u05D1""#),
                problem("yiddish", .notStoredForm(storedForm: stored(0x05D0, 0x05B7, 0x05D1)))),
            e(
                "yiddish shin with dagesh and sin dot as one scalar", entry(yiddish: #""\uFB2D""#),
                problem("yiddish", .notStoredForm(storedForm: stored(0x05E9, 0x05BC, 0x05C2)))),
            e(
                "yiddish with marks out of order", entry(yiddish: #""\u05E9\u05C2\u05BC""#),
                problem("yiddish", .notStoredForm(storedForm: stored(0x05E9, 0x05BC, 0x05C2)))),
            // Y3: allowed characters.
            e("yiddish with a Latin letter", entry(yiddish: "דאטןx"), problem("yiddish", .disallowedCharacter(scalarOffset: 4, scalar: "x"))),
            e("yiddish with a digit", entry(yiddish: "דאטן1"), problem("yiddish", .disallowedCharacter(scalarOffset: 4, scalar: "1"))),
            e("yiddish with a leading underscore", entry(yiddish: "_דאטן"), problem("yiddish", .disallowedCharacter(scalarOffset: 0, scalar: "_"))),
            // Task 0189 (D-0144 item 2; before it: "yiddish with a maqaf", דאטן־זיצונג, refused): a maqaf
            // between two words of an entry is allowed; one that joins nothing is still refused.
            e("yiddish with a trailing maqaf", entry(yiddish: "דאטן־"), problem("yiddish", .disallowedCharacter(scalarOffset: 4, scalar: "\u{05BE}"))),
            e("yiddish with a leading gershayim", entry(yiddish: "״דאטן"), problem("yiddish", .disallowedCharacter(scalarOffset: 0, scalar: "\u{05F4}"))),
            e("yiddish with a trailing gershayim", entry(yiddish: "דאטן״"), problem("yiddish", .disallowedCharacter(scalarOffset: 4, scalar: "\u{05F4}"))),
            e("yiddish with a mark on the wrong letter", entry(yiddish: #""ד\u05B7""#), problem("yiddish", .disallowedCharacter(scalarOffset: 1, scalar: "\u{05B7}"))),
            e("yiddish with two marks on one letter", entry(yiddish: #""פ\u05BC\u05BF""#), problem("yiddish", .disallowedCharacter(scalarOffset: 2, scalar: "\u{05BF}"))),
            e("yiddish with a zero-width joiner", entry(yiddish: #""דא\u200Dטן""#), problem("yiddish", .disallowedCharacter(scalarOffset: 2, scalar: "\u{200D}"))),
            e("yiddish with a left-to-right mark", entry(yiddish: #""דא\u200Eטן""#), problem("yiddish", .disallowedCharacter(scalarOffset: 2, scalar: "\u{200E}"))),
            e("yiddish with a trailing space", entry(yiddish: #""דאטן ""#), problem("yiddish", .disallowedCharacter(scalarOffset: 4, scalar: " "))),
            e("yiddish with an inner space", entry(yiddish: #""דא טן""#), problem("yiddish", .disallowedCharacter(scalarOffset: 2, scalar: " "))),
            // Y4: final forms.
            e("yiddish with a bare tsadi at the end", entry(yiddish: "נעצ"), problem("yiddish", .wrongFinalForms(expected: "נעץ"))),
            e("yiddish with a final kaf at the start", entry(yiddish: "ךלב"), problem("yiddish", .wrongFinalForms(expected: "כלב"))),
            // english.
            e("english Capitalized", entry(english: "Data"), problem("english", .invalidEnglishWord)),
            e("english single capital", entry(english: "X"), problem("english", .invalidEnglishWord)),
            e("english iOS", entry(english: "iOS"), problem("english", .invalidEnglishWord)),
            e("english utf8", entry(english: "utf8"), problem("english", .invalidEnglishWord)),
            e("english is_empty", entry(english: "is_empty"), problem("english", .invalidEnglishWord)),
            e("english empty", entry(english: #""""#), problem("english", .invalidEnglishWord)),
            e("english camelCase", entry(english: "isEmpty"), problem("english", .invalidEnglishWord)),
            e("english Url", entry(english: "Url"), problem("english", .invalidEnglishWord)),
            e("english with a hyphen", entry(english: #""is-empty""#), problem("english", .invalidEnglishWord)),
            e("english with a space", entry(english: #""data ""#), problem("english", .invalidEnglishWord)),
            // sense, note.
            e("sense is empty", entry(sense: #""""#), problem("sense", .empty)),
            e("sense is only spaces", entry(sense: #""  ""#), problem("sense", .empty)),
            e("note is empty", entry(note: #""""#), problem("note", .empty)),
            e("note is only spaces", entry(note: #""  ""#), problem("note", .empty)),
            // keyword.
            e("keyword yes", entry(extra: "keyword: yes"), .wrongType(c4, key: "keyword", expected: .boolean)),
            e("keyword 1", entry(extra: "keyword: 1"), .wrongType(c4, key: "keyword", expected: .boolean)),
            e("keyword is a list", entry(extra: "keyword: [true]"), .wrongType(c4, key: "keyword", expected: .boolean)),
            e("keyword on an acronym", entry(yiddish: "ור״ל", english: "URL", extra: "keyword: true"), problem("keyword", .keywordNeedsLowerCaseEnglish)),
            e("keyword on a Yiddish-only entry", "{yiddish: מאדול, sense: s, keyword: true, note: n}", problem("keyword", .keywordNeedsLowerCaseEnglish)),
            // variants.
            e("variants is a scalar", entry(extra: "variants: x"), .wrongType(c4, key: "variants", expected: .list)),
            e("a variant equal to the official spelling", entry(extra: "variants: [דאטן]"), problem("variants", .variantIsOfficialSpelling)),
            e("a variant listed twice", entry(extra: "variants: [דאטנ, דאטנ]"), problem("variants", .duplicateVariant)),
            e(
                "a variant in presentation form", entry(extra: #"variants: ["\uFB2E"]"#),
                problem("variants", .notStoredForm(storedForm: stored(0x05D0, 0x05B7)))),
            e("a variant in Latin", entry(extra: "variants: [data]"), problem("variants", .disallowedCharacter(scalarOffset: 0, scalar: "d"))),
            e("a variant with a maqaf", entry(extra: "variants: [דא־טן]"), problem("variants", .disallowedCharacter(scalarOffset: 2, scalar: "\u{05BE}"))),
            e("a variant that is empty", entry(extra: #"variants: [""]"#), problem("variants", .empty)),
            e(
                "a variant with a zero-width space", entry(extra: #"variants: ["דא\u200Bטן"]"#),
                problem("variants", .disallowedCharacter(scalarOffset: 2, scalar: "\u{200B}"))),
        ]
    }()

    @Test("entry-level rules", arguments: entryErrors)
    func entryLevel(_ c: LoadErrorCase) {
        expectError(c.expected) { try W02.load(c.role, c.text) }
    }

    // MARK: Entries that load

    @Test("YAML 1.1 booleans and null are plain English words", arguments: ["on", "off", "yes", "no", "null", "true", "false"])
    func yamlTrapWordsAreStrings(_ word: String) throws {
        let lexicon = try W02.load(.canonical, canonicalWith([entry(english: word)]))
        #expect(lexicon.entries.count == 1)
        #expect(lexicon.entries[0].english == word)
        #expect(lexicon.entries[0].casing == .word)
        let noteTrap = try W02.load(.canonical, canonicalWith([entry(note: word)]))
        #expect(noteTrap.entries[0].note == word)
    }

    @Test func aYiddishOnlyEntryLoads() throws {
        let lexicon = try W02.load(.canonical, canonicalWith(["{yiddish: מאדול, sense: s, note: n}"]))
        #expect(lexicon.entries.count == 1)
        #expect(lexicon.entries[0].english == nil)
        #expect(lexicon.entries[0].casing == nil)
        #expect(lexicon.entries[0].sense == "s")
        #expect(lexicon.entries[0].keyword == false)
        #expect(lexicon.entries[0].variants.isEmpty)
        #expect(lexicon.keywordEntries.isEmpty)
    }

    @Test func aNonFinalVariantIsAccepted() throws {
        let lexicon = try W02.load(.canonical, canonicalWith([entry(extra: "variants: [דאטנ]")]))
        #expect(lexicon.officialSpelling(ofVariant: "דאטנ").map { scalars($0) } == scalars("דאטן"))
    }

    @Test func aVariantMayUsePointingOutsideTheSixteenLetters() throws {
        let lexicon = try W02.load(
            .canonical,
            canonicalWith([#"{yiddish: "צ\u05F2\u05B7ט", english: time, note: n, variants: ["ציי\u05B7ט"]}"#]))
        #expect(lexicon.entries.count == 1)
        #expect(
            lexicon.officialSpelling(ofVariant: "ציי\u{05B7}ט").map { scalars($0) } == scalars(time))
    }

    @Test func everyAllowedPointedLetterIsAcceptedAsAnOfficialSpelling() throws {
        let letters: [[UInt32]] = [
            [0x05D0, 0x05B7], [0x05D0, 0x05B8], [0x05E4, 0x05BC], [0x05E4, 0x05BF], [0x05F2, 0x05B7],
            [0x05DB, 0x05BC], [0x05E9, 0x05C2], [0x05EA, 0x05BC], [0x05D5, 0x05BC], [0x05D9, 0x05B4],
            [0x05D1, 0x05BC], [0x05D1, 0x05BF], [0x05D3, 0x05BC], [0x05D2, 0x05BC], [0x05EA, 0x05BF],
            [0x05DB, 0x05BF],
        ]
        for letter in letters {
            // A word of three letters with the pointed letter in the middle, spelled with escapes.
            let word = str([0x05D3] + letter + [0x05D8])
            let escaped = (["\\u05D3"] + letter.map { "\\u" + String(format: "%04X", $0) } + ["\\u05D8"]).joined()
            let text = canonicalWith(["{yiddish: \"\(escaped)\", english: data, note: n}"])
            let lexicon = try W02.load(.canonical, text)
            expectScalars(lexicon.entries[0].yiddish, word, "letter \(letter)")
        }
    }

    @Test func officialSpellingsMayContainAGershayimInsideAnAcronym() throws {
        let lexicon = try W02.load(.canonical, canonicalWith([entry(yiddish: "ור״ל", english: "URL")]))
        expectScalars(lexicon.entries[0].yiddish, "ור״ל")
        #expect(lexicon.entries[0].casing == .acronym)
    }

    @Test func keywordEntriesFollowTheEntriesOrderAndSkipDroppedEntries() throws {
        let lexicon = try loadBoth(
            [
                "{yiddish: לאז, english: let, keyword: true, note: n}",
                "{yiddish: דאטן, english: data, note: n}",
                "{yiddish: ווער, english: var, keyword: true, note: n}",
                "{yiddish: פאר, english: for, keyword: false, note: n}",
            ],
            [
                "{yiddish: צוריק, english: return, keyword: true, note: n}",
                // dropped: same sense as the canonical `let`
                "{yiddish: ליסט, english: let, keyword: true, note: n}",
            ])
        func keywordEntry(_ yiddish: String, _ english: String, _ file: String, _ line: Int) -> DictionaryEntry {
            DictionaryEntry(
                dictionary: .keywords, namespace: .keywords,
                english: Signature(baseName: english, argumentLabels: nil),
                yiddish: Signature(baseName: yiddish, argumentLabels: nil), location: Loc(file: file, line: line))
        }
        let expected = [
            keywordEntry("לאז", "let", "canonical.yaml", 4),
            keywordEntry("ווער", "var", "canonical.yaml", 6),
            keywordEntry("צוריק", "return", "suggested.yaml", 4),
        ]
        #expect(lexicon.keywordEntries.map { fp($0) } == expected.map { fp($0) })
        #expect(lexicon.conflicts.count == 1)
    }

    // MARK: Across entries

    static let crossEntryErrors: [LoadErrorCase] = {
        func pair(
            _ note: String, role: Tier = .canonical, _ first: String, _ second: String, _ expected: GikhError
        ) -> LoadErrorCase {
            LoadErrorCase(note: note, role: role, text: W02.tierText(role, [first, second]), expected: expected)
        }
        func r(_ tier: Tier, _ line: Int, _ yiddish: String, _ english: String?, _ sense: String? = nil) -> EntryReference {
            ref(tier, "t.yaml", line, yiddish, english, sense)
        }
        return [
            pair(
                "same english, different yiddish", entry(yiddish: "דאטן", english: "data"), entry(yiddish: "דאטע", english: "data"),
                .duplicateSense(first: r(.canonical, 4, "דאטן", "data"), second: r(.canonical, 5, "דאטע", "data"))),
            pair(
                "same english, same yiddish", entry(yiddish: "דאטן", english: "data"), entry(yiddish: "דאטן", english: "data"),
                .duplicateSense(first: r(.canonical, 4, "דאטן", "data"), second: r(.canonical, 5, "דאטן", "data"))),
            pair(
                "an entry without sense claims every sense", entry(yiddish: "שטעלן", english: "set"),
                entry(yiddish: "סכום", english: "set", sense: "b"),
                .duplicateSense(first: r(.canonical, 4, "שטעלן", "set"), second: r(.canonical, 5, "סכום", "set", "b"))),
            pair(
                "an entry without sense claims every sense (other order)", entry(yiddish: "סכום", english: "set", sense: "b"),
                entry(yiddish: "שטעלן", english: "set"),
                .duplicateSense(first: r(.canonical, 4, "סכום", "set", "b"), second: r(.canonical, 5, "שטעלן", "set"))),
            pair(
                "same sense tag on two senses of one english word", entry(yiddish: "שטעלן", english: "set", sense: "a"),
                entry(yiddish: "סכום", english: "set", sense: "a"),
                .duplicateSense(first: r(.canonical, 4, "שטעלן", "set", "a"), second: r(.canonical, 5, "סכום", "set", "a"))),
            pair(
                "two yiddish-only entries with the same sense", "{yiddish: מאדול, sense: m, note: n}", "{yiddish: פאקעט, sense: m, note: n}",
                .duplicateSense(first: r(.canonical, 4, "מאדול", nil, "m"), second: r(.canonical, 5, "פאקעט", nil, "m"))),
            pair(
                "a variant of the first is the yiddish of the second", entry(yiddish: time, english: "time", extra: "variants: [צייט]"),
                entry(yiddish: "צייט", english: "hour"),
                .variantConflict(variant: "צייט", first: r(.canonical, 4, time, "time"), second: r(.canonical, 5, "צייט", "hour"))),
            pair(
                "a variant of the second is the yiddish of the first", entry(yiddish: "צייט", english: "hour"),
                entry(yiddish: time, english: "time", extra: "variants: [צייט]"),
                .variantConflict(variant: "צייט", first: r(.canonical, 4, "צייט", "hour"), second: r(.canonical, 5, time, "time"))),
            pair(
                "the same variant claimed by two different official spellings",
                entry(yiddish: time, english: "time", extra: "variants: [צייט]"),
                entry(yiddish: time + "ן", english: "times", extra: "variants: [צייט]"),
                .variantConflict(variant: "צייט", first: r(.canonical, 4, time, "time"), second: r(.canonical, 5, "צ\u{05F2}\u{05B7}טן", "times"))),
            pair(
                "the same sense clash in the suggested tier", role: .suggested, entry(yiddish: "דאטן", english: "data"),
                entry(yiddish: "דאטע", english: "data"),
                .duplicateSense(first: r(.suggested, 4, "דאטן", "data"), second: r(.suggested, 5, "דאטע", "data"))),
            pair(
                "a variant conflict in the suggested tier", role: .suggested,
                entry(yiddish: time, english: "time", extra: "variants: [צייט]"),
                entry(yiddish: "צייט", english: "hour"),
                .variantConflict(variant: "צייט", first: r(.suggested, 4, time, "time"), second: r(.suggested, 5, "צייט", "hour"))),
        ]
    }()

    @Test("rules across the entries of one tier", arguments: crossEntryErrors)
    func crossEntry(_ c: LoadErrorCase) {
        expectError(c.expected) { try W02.load(c.role, c.text) }
    }

    @Test("pairs of entries that load", arguments: [
        [
            "{yiddish: שטעלן, english: set, sense: a, note: n}", "{yiddish: סכום, english: set, sense: b, note: n}",
        ],
        ["{yiddish: פון, english: from, note: n}", "{yiddish: פון, english: of, note: n}"],
        [
            #"{yiddish: פון, english: from, note: n, variants: ["\u05E4\u05BFון"]}"#,
            #"{yiddish: פון, english: of, note: n, variants: ["\u05E4\u05BFון"]}"#,
        ],
        ["{yiddish: מאדול, sense: a, note: n}", "{yiddish: פאקעט, sense: b, note: n}"],
        ["{yiddish: מאדול, sense: a, note: n}", "{yiddish: דאטן, english: data, sense: a, note: n}"],
    ])
    func pairsThatLoad(_ entries: [String]) throws {
        for role in [Tier.canonical, .suggested] {
            let lexicon = try W02.load(role, W02.tierText(role, entries))
            #expect(lexicon.entries.count == 2, "\(role)")
            #expect(lexicon.conflicts.isEmpty, "\(role)")
        }
    }

    // MARK: Candidates

    static let candidateErrors: [LoadErrorCase] = {
        func e(_ note: String, _ entry: String, _ expected: GikhError) -> LoadErrorCase {
            LoadErrorCase(note: note, role: .candidates, text: W02.tierText(.candidates, [entry]), expected: expected)
        }
        return [
            e("unknown origin", candidate(origin: "celtic"), .invalidValue(c4, key: "origin", problem: .unknownOrigin("celtic"))),
            e("origin is case-sensitive", candidate(origin: "Germanic"), .invalidValue(c4, key: "origin", problem: .unknownOrigin("Germanic"))),
            e("no etymology", candidate(etymology: nil), .missingKey(c4, key: "etymology")),
            e("no register", candidate(register: nil), .missingKey(c4, key: "register")),
            e("no origin", candidate(origin: nil), .missingKey(c4, key: "origin")),
            e("no origin, register or etymology", candidate(origin: nil, register: nil, etymology: nil), .missingKey(c4, key: "origin")),
            e("no note", candidate(note: nil), .missingKey(c4, key: "note")),
            e("empty register", candidate(register: #""""#), .invalidValue(c4, key: "register", problem: .empty)),
            e("empty etymology", candidate(etymology: #""""#), .invalidValue(c4, key: "etymology", problem: .empty)),
            e(
                "alternative with wrong final forms", candidate(extra: "alternatives: [נעצ]"),
                .invalidValue(c4, key: "alternatives", problem: .wrongFinalForms(expected: "נעץ"))),
            e(
                "alternative in presentation form", candidate(extra: #"alternatives: ["\uFB2E"]"#),
                .invalidValue(c4, key: "alternatives", problem: .notStoredForm(storedForm: "\u{05D0}\u{05B7}"))),
            e(
                "alternative in Latin", candidate(extra: "alternatives: [data]"),
                .invalidValue(c4, key: "alternatives", problem: .disallowedCharacter(scalarOffset: 0, scalar: "d"))),
            e("alternatives is a scalar", candidate(extra: "alternatives: x"), .wrongType(c4, key: "alternatives", expected: .list)),
            e("keyword is not a candidate key", candidate(extra: "keyword: true"), .unknownKey(c4, key: "keyword")),
            e("yiddish is checked as in the other tiers", candidate(yiddish: "נעצ"), .invalidValue(c4, key: "yiddish", problem: .wrongFinalForms(expected: "נעץ"))),
            e("english is checked as in the other tiers", candidate(english: "Store"), .invalidValue(c4, key: "english", problem: .invalidEnglishWord)),
        ]
    }()

    @Test("candidate rules", arguments: candidateErrors)
    func candidateRules(_ c: LoadErrorCase) {
        expectError(c.expected) { try W02.load(c.role, c.text) }
    }

    @Test func candidatesLoadWithoutCrossEntryRules() throws {
        let one = candidate()
        let lexicon = try W02.load(.candidates, W02.tierText(.candidates, [one, one, candidate(yiddish: "געשעפט")]))
        #expect(lexicon.candidates.count == 3)
        #expect(lexicon.entries.isEmpty)
        #expect(lexicon.conflicts.isEmpty)
        #expect(lexicon.candidates.map(\.location.line) == [4, 5, 6])
        // A Yiddish-only candidate, with every origin.
        for origin in Origin.allCases {
            let text = W02.tierText(.candidates, ["{yiddish: מאדול, sense: s, note: n, origin: \(origin.rawValue), register: r, etymology: e}"])
            let loaded = try W02.load(.candidates, text)
            #expect(loaded.candidates[0].origin == origin)
            #expect(loaded.candidates[0].english == nil)
            #expect(loaded.candidates[0].sense == "s")
            #expect(loaded.candidates[0].alternatives.isEmpty)
        }
    }

    // MARK: Error precedence: the first problem wins

    static let precedenceErrors: [LoadErrorCase] = [
        LoadErrorCase(
            note: "an unknown key beats a missing note", role: .canonical,
            text: canonicalWith(["{yiddish: דאטן, english: data, colour: x}"]), expected: .unknownKey(c4, key: "colour")),
        LoadErrorCase(
            note: "an unknown key beats an invalid value", role: .canonical,
            text: canonicalWith([entry(yiddish: "נעצ", extra: "colour: x")]), expected: .unknownKey(c4, key: "colour")),
        LoadErrorCase(
            note: "a missing key beats an invalid value", role: .canonical,
            text: canonicalWith(["{yiddish: נעצ, english: data}"]), expected: .missingKey(c4, key: "note")),
        LoadErrorCase(
            note: "yiddish is the first missing key", role: .canonical,
            text: canonicalWith(["{}"]), expected: .missingKey(c4, key: "yiddish")),
        LoadErrorCase(
            note: "english is the second missing key", role: .canonical,
            text: canonicalWith(["{yiddish: דאטן}"]), expected: .missingKey(c4, key: "english")),
        LoadErrorCase(
            note: "an invalid yiddish beats an invalid english", role: .canonical,
            text: canonicalWith([entry(yiddish: "נעצ", english: "Data")]),
            expected: .invalidValue(c4, key: "yiddish", problem: .wrongFinalForms(expected: "נעץ"))),
        LoadErrorCase(
            note: "an invalid english beats an invalid sense", role: .canonical,
            text: canonicalWith([entry(english: "Data", sense: #""""#)]),
            expected: .invalidValue(c4, key: "english", problem: .invalidEnglishWord)),
        LoadErrorCase(
            note: "an invalid sense beats an invalid note", role: .canonical,
            text: canonicalWith([entry(sense: #""""#, note: #""""#)]),
            expected: .invalidValue(c4, key: "sense", problem: .empty)),
        LoadErrorCase(
            note: "an invalid note beats an invalid keyword", role: .canonical,
            text: canonicalWith([entry(yiddish: "ור״ל", english: "URL", note: #""""#, extra: "keyword: true")]),
            expected: .invalidValue(c4, key: "note", problem: .empty)),
        LoadErrorCase(
            note: "the stored-form problem beats the allowed-character problem", role: .canonical,
            text: canonicalWith([entry(yiddish: #""\uFB2Ex""#)]),
            expected: .invalidValue(c4, key: "yiddish", problem: .notStoredForm(storedForm: "\u{05D0}\u{05B7}x"))),
        LoadErrorCase(
            note: "the allowed-character problem beats the final-form problem", role: .canonical,
            text: canonicalWith([entry(yiddish: "נעצx")]),
            expected: .invalidValue(c4, key: "yiddish", problem: .disallowedCharacter(scalarOffset: 3, scalar: "x"))),
        LoadErrorCase(
            note: "an invalid entry 4 beats duplicates at 5 and 6", role: .canonical,
            text: canonicalWith([
                entry(yiddish: "דאטן", english: "Data"),
                entry(yiddish: "זיצונג", english: "session"),
                entry(yiddish: "סעסיע", english: "session"),
            ]),
            expected: .invalidValue(c4, key: "english", problem: .invalidEnglishWord)),
        LoadErrorCase(
            note: "an invalid late entry beats duplicates before it", role: .canonical,
            text: canonicalWith([
                entry(yiddish: "זיצונג", english: "session"),
                entry(yiddish: "סעסיע", english: "session"),
                entry(yiddish: "דאטן", english: "Data"),
            ]),
            expected: .invalidValue(Loc(file: "t.yaml", line: 6), key: "english", problem: .invalidEnglishWord)),
        LoadErrorCase(
            note: "a variant conflict between entries 4 and 5 is found before a duplicate sense with entry 6",
            role: .canonical,
            text: W02.tierText(.canonical, [
                entry(yiddish: "זיצונג", english: "session", extra: "variants: [סעסיע]"),
                entry(yiddish: "סעסיע", english: "hour"),
                entry(yiddish: "זיצונגען", english: "session"),
            ]),
            expected: .variantConflict(
                variant: "סעסיע", first: ref(.canonical, "t.yaml", 4, "זיצונג", "session"),
                second: ref(.canonical, "t.yaml", 5, "סעסיע", "hour"))),
    ]

    @Test("the first problem wins", arguments: precedenceErrors)
    func precedence(_ c: LoadErrorCase) {
        expectError(c.expected) { try W02.load(c.role, c.text) }
    }

    @Test func aCanonicalErrorBeatsASuggestedError() {
        let canonical = SourceText(text: W02.tierText(.canonical, [entry(english: "Data")]), file: "c.yaml")
        let suggested = SourceText(text: W02.tierText(.suggested, [entry(yiddish: "נעצ")]), file: "s.yaml")
        expectError(.invalidValue(Loc(file: "c.yaml", line: 4), key: "english", problem: .invalidEnglishWord)) {
            try Lexicon.load(canonical: canonical, suggested: suggested)
        }
    }

    @Test func aSuggestedErrorBeatsACandidatesError() {
        let suggested = SourceText(text: W02.tierText(.suggested, [entry(yiddish: "נעצ")]), file: "s.yaml")
        let candidates = SourceText(text: W02.tierText(.candidates, [candidate(origin: "celtic")]), file: "k.yaml")
        expectError(.invalidValue(Loc(file: "s.yaml", line: 4), key: "yiddish", problem: .wrongFinalForms(expected: "נעץ"))) {
            try Lexicon.load(canonical: W02.emptyTier(.canonical), suggested: suggested, candidates: candidates)
        }
    }

    @Test func aCandidatesErrorIsReportedWithItsOwnLabel() {
        let candidates = SourceText(text: W02.tierText(.candidates, [candidate(origin: "celtic")]), file: "k.yaml")
        expectError(.invalidValue(Loc(file: "k.yaml", line: 4), key: "origin", problem: .unknownOrigin("celtic"))) {
            try Lexicon.load(canonical: W02.emptyTier(.canonical), suggested: W02.emptyTier(.suggested), candidates: candidates)
        }
    }

    @Test func tierMismatchNamesTheFileWhoseTierIsWrong() {
        let suggested = SourceText(text: "format: 1\ntier: canonical\nentries: []\n", file: "my-suggested.yaml")
        expectError(.tierMismatch(file: "my-suggested.yaml", expected: .suggested, found: "canonical")) {
            try Lexicon.load(canonical: W02.emptyTier(.canonical), suggested: suggested)
        }
    }

    @Test func aMissingCandidatesTextMeansAnEmptyTier() throws {
        let lexicon = try Lexicon.load(canonical: W02.emptyTier(.canonical), suggested: W02.emptyTier(.suggested))
        #expect(lexicon.entries.isEmpty)
        #expect(lexicon.candidates.isEmpty)
        #expect(lexicon.conflicts.isEmpty)
        #expect(lexicon.keywordEntries.isEmpty)
    }
}
