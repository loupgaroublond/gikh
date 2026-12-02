// Task 0165, findings F3 and F5 of evidence/W08/0138-0141-review.md: D-0115 choice 1 had no test.
// `LexiconCheck.withoutCompilerNamedLabels` writes `_` for the label `wrappedValue` of an INITIALIZER entry
// whose English label at the same position is `wrappedValue` too, so that `gikh bridge --lexicon-check` does
// not read it for Latin letters; nothing else is exempt. Mutations M5 (any label that is the same in English
// and Yiddish) and M5b (any entry, not only `init`) of the review survived the whole suite.
// All of these pass at fc71840f. The Yiddish words are placeholders.

import Testing
import GikhCore

@Suite struct T0165_LexiconCheckException {

    static func checked(_ namespace: String, _ english: String, _ yiddish: String) throws -> DictionaryEntry {
        LexiconCheck.withoutCompilerNamedLabels(try plainEntry(.bibliotek, namespace, english, yiddish))
    }

    static func refused(_ entry: DictionaryEntry) -> Bool {
        !LexiconCheck.namesWithLatinLetters(in: [entry]).isEmpty
    }

    @Test func wrappedValueOfAnInitializerIsNotRead() throws {
        let entry = try Self.checked("Kit.Option", "init(wrappedValue:name:)", "(wrappedValue:נאמען:)")
        #expect(entry.yiddish.argumentLabels?.map { fp($0) } == ["_", "נאמען"].map { fp($0) })
        #expect(!Self.refused(entry))
        // Without the exception the entry is refused: the exception is what lets it through.
        #expect(Self.refused(try plainEntry(.bibliotek, "Kit.Option", "init(wrappedValue:name:)", "(wrappedValue:נאמען:)")))
    }

    /// Kills M5: another label that reads the same in English and Yiddish is still refused.
    @Test func anotherLatinLabelOfAnInitializerIsStillRefused() throws {
        let entry = try Self.checked("Kit.Option", "init(wrappedValue:name:)", "(wrappedValue:name:)")
        #expect(entry.yiddish.argumentLabels == ["_", "name"])
        #expect(Self.refused(entry))
        #expect(Self.refused(try Self.checked("Kit.Box", "init(name:)", "(name:)")))
    }

    /// Kills M5b: only an initializer's label is exempt.
    @Test func wrappedValueOfAMethodIsStillRefused() throws {
        let entry = try Self.checked("Kit.Option", "wrap(wrappedValue:)", "וויקל(wrappedValue:)")
        #expect(entry.yiddish.argumentLabels == ["wrappedValue"])
        #expect(Self.refused(entry))
    }

    @Test func wrappedValueIsExemptOnlyAtThePositionOfTheEnglishOne() throws {
        // A Yiddish label `wrappedValue` where the English label is another word is a Latin name like any other.
        let entry = try Self.checked("Kit.Option", "init(value:name:)", "(wrappedValue:נאמען:)")
        #expect(entry.yiddish.argumentLabels?.first == "wrappedValue")
        #expect(Self.refused(entry))
        // And a translated label where the English is `wrappedValue` is left as it is.
        let translated = try Self.checked("Kit.Box", "init(wrappedValue:)", "(ווערט:)")
        #expect(translated.yiddish.argumentLabels?.map { fp($0) } == ["ווערט"].map { fp($0) })
        #expect(!Self.refused(translated))
    }

    @Test func anEntryWithoutLabelsIsReturnedAsItIs() throws {
        let entry = try plainEntry(.bibliotek, "Kit", "Box", "״קעסטל")
        #expect(LexiconCheck.withoutCompilerNamedLabels(entry) == entry)
    }
}
