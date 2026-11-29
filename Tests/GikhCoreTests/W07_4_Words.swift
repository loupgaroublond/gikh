// W07.4: every Yiddish word of generated names is in the lexicon; missing and ambiguous words leave
// symbols unwrapped instead of being invented.
// Plan: docs/w07-test-plan.md section 6.1. Fixtures: Tests/Fixtures/W07/ (standard run, lexicon,
// expected/, macros-and-selectors.yaml).

import Testing
import GikhCore

@Suite struct W07_4_Words {

    @Test func theStandardRunsDictionaryTwoHasNoMissingWord() throws {
        let manifest = try W07.generate().manifest
        let missing = LexiconCheck.missingWords(in: manifest.dictionaryEntries, lexicon: try W07.lexicon())
        #expect(missing.map { fp($0) } == [])
    }

    @Test func dictionaryFiveHasNoMissingWord() throws {
        let entries = try W07.dictionary5().map(\.entry)
        let missing = LexiconCheck.missingWords(in: entries, lexicon: try W07.lexicon())
        #expect(missing.map { fp($0) } == [])
    }

    @Test func aMissingWordLeavesItsSymbolUnwrapped() throws {
        let suggested = try W07.replacingLine(
            "  - {yiddish: שפאלט, english: slot, note: placeholder}", with: [],
            in: try W07.lexiconText("suggested.yaml"))
        let generation = try W07.generate(lexicon: try W07.lexicon(suggested: suggested))
        let manifest = generation.manifest
        #expect(
            !manifest.entries.contains { scalars($0.english.text) == scalars("subscript(slot:)") },
            "subscript(slot:) is not an entry")
        let expected = [
            try W07.unwrapped("Kit", "frobnicate()", .missingWords, .untranslated, words: ["frobnicate"]),
            try W07.unwrapped("Kit", "log(_:)", .variadic, .variadic),
            try W07.unwrapped("Kit.Box", "old", .deprecated, nil),
            try W07.unwrapped("Kit.Box", "subscript(slot:)", .missingWords, .untranslated, words: ["slot"]),
            try W07.unwrapped("Kit.Store", "init()", .noRenameNeeded, nil),
        ]
        #expect(manifest.unwrapped.map { fp($0) } == expected.map { fp($0) }, "unwrapped")
        let wrapper = try W07.deletingLines(48...58, from: try W07.expectedWrapper())
        #expect(generation.files.count == 2, "file count")
        if let first = generation.files.first {
            expectW07Bytes(first.text, wrapper, "wrapper without the subscript")
        }
    }

    @Test func anAmbiguousWordLeavesEverySymbolUsingItUnwrapped() throws {
        let suggested = try W07.replacingLine(
            "  - {yiddish: ווערט, english: value, note: placeholder}",
            with: [
                "  - {yiddish: ווערט, english: value, sense: worth, note: placeholder}",
                "  - {yiddish: ווערד, english: value, sense: amount, note: placeholder}",
            ],
            in: try W07.lexiconText("suggested.yaml"))
        let manifest = try W07.generate(lexicon: try W07.lexicon(suggested: suggested)).manifest
        for (namespace, english) in [("Kit.Box", "init(value:)"), ("Kit.Box", "value"), ("Kit", "makeBox(value:)")] {
            let isEntry = manifest.entries.contains {
                scalars($0.namespace.path) == scalars(namespace) && scalars($0.english.text) == scalars(english)
            }
            #expect(!isEntry, "\(namespace) \(english) is not an entry")
            let hits = manifest.unwrapped.filter {
                scalars($0.namespace.path) == scalars(namespace) && scalars($0.english.text) == scalars(english)
            }
            let expected = try W07.unwrapped(namespace, english, .ambiguousWords, .untranslated, words: ["value"])
            #expect(hits.map { fp($0) } == [fp(expected)], "\(namespace) \(english)")
        }
    }

    @Test func missingWordsOfTheStandardRunIsExactlyFrobnicate() throws {
        let words = try BibliotekGenerator.missingWords(
            interfaces: [try W07.kit()], config: try W07.config(), selection: try W07.selection(),
            lexicon: try W07.lexicon())
        let expected = BibliotekMissingWord(english: "frobnicate", ambiguous: false, usedBy: ["Kit frobnicate()"])
        #expect(words.map { fp($0) } == [fp(expected)])
    }

    @Test func aManifestWordMissingFromTheLexiconIsReported() throws {
        let text = try W07.replacingLine(
            "  - {namespace: \"Kit.Box\", english: \"value\", yiddish: \"ווערט\", kind: var}",
            with: ["  - {namespace: \"Kit.Box\", english: \"value\", yiddish: \"זאכן\", kind: var}"],
            in: try W07.expectedManifestText())
        let manifest = try BibliotekManifest.load(SourceText(text: text, file: "manifest.yaml"))
        let missing = LexiconCheck.missingWords(in: manifest.dictionaryEntries, lexicon: try W07.lexicon())
        let entry = DictionaryEntry(
            dictionary: .bibliotek, namespace: Namespace("Kit.Box"), english: try W07.sig("value"),
            yiddish: try W07.sig("זאכן"), location: nil)
        #expect(missing.map { fp($0) } == [fp(MissingWord(word: "זאכן", usedBy: [entry]))])
    }
}
