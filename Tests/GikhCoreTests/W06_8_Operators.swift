// W06.8: A→B asks for no dictionary-3 entry for an operator or for a name it left exactly as
// written (task 0090, D-0051 item 6; review evidence/W06/review.md F2). A function beside them
// whose label needs an entry still gets it; the entries load; the round trip is byte-exact.
// Fixtures: Tests/Fixtures/W06/keyword-variants (lexicon/, table/, mode-a/operators.swift).

import Foundation
import Testing
import GikhCore

@Suite struct W06_8_Operators {

    /// The one entry A→B must ask for: `load(from:)`, because פון reads as from and of.
    static func loadEntry() throws -> DictionaryEntry {
        try W06.entry(.project, "Shop", "load(from:)", "לאדן(פון:)")
    }

    static let loadEntryText =
        "format: 1\nnames:\n  - namespace: Shop\n    english: \"load(from:)\"\n    yiddish: \"לאדן(פון:)\"\n"
        + "    note: \"Added by gikh to-yiddish: its Yiddish has more than one English reading.\"\n"

    @Test func operatorsAndAKeptNameGetNoEntryAndTheFunctionBesideThemDoes() throws {
        let r = try KV7.aToB("operators", try KV7.words())
        W06.expectLines(
            r.projectAdditions.map { W06.fp($0) }, [W06.fp(try Self.loadEntry())], "operators: projectAdditions")
    }

    @Test func theOnlyWarningIsTheKeptName() throws {
        let r = try KV7.aToB("operators", try KV7.words())
        W06.expectLines(
            W06.warningLines(r.warnings, file: "operators.swift"), [KV7.noWord("operators.swift", 17, 5, "caf\u{E9}")],
            "operators: warnings")
    }

    @Test func theAdditionsAppendAndLoad() throws {
        let r = try KV7.aToB("operators", try KV7.words())
        let text = try ProjectDictionary.appending(r.projectAdditions, to: nil)
        W06.expectBytes(text, Self.loadEntryText, "appending(projectAdditions, to: nil)")
        let loaded = try ProjectDictionary.load(SourceText(text: text, file: ProjectDictionary.fileName)).entries
        #expect(loaded.count == 1)
        #expect(LexiconCheck.missingWords(in: loaded, lexicon: try KV7.wordsLexicon()).isEmpty)
    }

    @Test func operatorsRoundTripByteForByte() throws {
        let d = try KV7.words(project: [try Self.loadEntry()])
        let b = try KV7.aToB("operators", d)
        #expect(b.projectAdditions.isEmpty, "with the entry present: \(b.projectAdditions.map { W06.fp($0) })")
        let f = try ModeBFormatter.format(b.text, spellings: try KV7.spellings(), keywords: try KV7.keywords())
        W06.expectBytes(f.text, b.text, "operators: A→B output is keyword-aware fmt form")
        #expect(
            try KV7.keywordUses(b.text)
                == ["struct", "var", "static", "func", "static", "func", "static", "prefix", "func", "let", "func"])
        let a = try KV7.bToA(b.text, d)
        W06.expectBytes(a.text, try KV7.modeA("operators"), "operators: A→B→A")
        // The kept name has no English either way (AB §6.2 step 2): the same warning as with no entry today.
        W06.expectLines(
            W06.warningLines(a.warnings, file: "kv.gikh"),
            [#"kv.gikh:17:8: warning: no English for "caf\#u{E9}"; it stays as written in "caf\#u{E9}""#],
            "operators: B→A warnings")
    }

    @Test(arguments: [
        "struct Point {\n    static func == (left: Point, right: Point) -> Bool {\n        true\n    }\n}\n",
        "struct Point {\n    static func + (left: Point, right: Point) -> Point {\n        left\n    }\n}\n",
        "struct Point {\n    static prefix func - (point: Point) -> Point {\n        point\n    }\n}\n",
        "struct Point {\n    static postfix func ++ (point: Point) -> Point {\n        point\n    }\n}\n",
    ])
    func anOperatorAloneAsksForNothing(_ modeA: String) throws {
        let d = try KV7.words()
        let r = try AToB.transpile(modeA, module: "Shop", dictionaries: d)
        #expect(r.projectAdditions.isEmpty, "\(r.projectAdditions.map { W06.fp($0) })")
        let a = try KV7.bToA(r.text, d)
        W06.expectBytes(a.text, modeA, "A→B→A")
    }

    @Test func aTopLevelNonASCIINameAsksForNothing() throws {
        let d = try KV7.words()
        let r = try AToB.transpile("let caf\u{E9} = 1\n", module: "Shop", dictionaries: d)
        #expect(r.projectAdditions.isEmpty, "\(r.projectAdditions.map { W06.fp($0) })")
        W06.expectLines(W06.warningLines(r.warnings, file: "c.swift"), [KV7.noWord("c.swift", 1, 5, "caf\u{E9}")], "caf\u{E9}: warnings")
        W06.expectBytes(try KV7.bToA(r.text, d).text, "let caf\u{E9} = 1\n", "caf\u{E9}: A→B→A")
    }
}
