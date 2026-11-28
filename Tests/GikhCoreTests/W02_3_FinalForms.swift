// W02.3: converting English words to Yiddish produces final forms at the end of every word,
// including before a maqaf, and non-final forms everywhere else.
// Plan: docs/w02-test-plan.md section 4. All comparisons are by Unicode scalars.

import Testing
import GikhCore

struct TextCase: Sendable, CustomTestStringConvertible {
    let input: String
    let output: String
    let note: String
    init(_ input: String, _ output: String, _ note: String = "") {
        self.input = input
        self.output = output
        self.note = note
    }
    init(unchanged input: String, _ note: String = "") { self.init(input, input, note) }
    var testDescription: String { "[\(hexScalars(input))] -> [\(hexScalars(output))] \(note)" }
}

/// Final letter, non-final letter.
struct FinalPair: Sendable, CustomTestStringConvertible {
    let name: String
    let final: String
    let nonFinal: String
    var testDescription: String { name }
}

@Suite struct W02_3_FinalForms {

    // MARK: 4a. applyingFinalForms

    static let finalFormCases: [TextCase] = [
        TextCase("נעצ", "נעץ", "bare non-final tsadi at the end"),
        TextCase("נעצ־זיצונג", "נעץ־זיצונג", "before a maqaf"),
        TextCase("ךלך", "כלך", "final kaf in first position"),
        TextCase("ןאמ", "נאם", "final nun first, bare mem last"),
        TextCase("צ", "ץ", "single letter word"),
        TextCase("דאטנ_נאמענ", "דאטן_נאמען", "before an underscore and at the end"),
        TextCase("דאטנ2", "דאטן2", "before a digit"),
        TextCase("״נעצ", "״נעץ", "after a leading gershayim"),
        TextCase("דאטנa", "דאטןa", "before a Latin letter"),
        TextCase("פונ abc", "פון abc", "before a space"),
        TextCase(unchanged: "מנכ״ל", "acronym: the letter before the gershayim is not a word end"),
        TextCase("רמב״מ", "רמב״ם", "acronym: only the last letter becomes final"),
        TextCase("עם״ב", "עמ״ב", "acronym: a final letter before the gershayim becomes non-final"),
        TextCase(unchanged: "הטטפ״ס", "acronym ending in samekh"),
        TextCase("נעצ״", "נעץ״", "trailing gershayim does not continue the word"),
        TextCase(
            unchanged: str(0x05E7, 0x05D0, 0x05B8, 0x05E4, 0x05BC), "pointed last letter (pe dagesh) stays"),
        TextCase(
            unchanged: str(0x05D1, 0x05E8, 0x05E2, 0x05E4, 0x05BF), "pointed last letter (pe rafe) stays"),
        TextCase(unchanged: str(0x05D0, 0x05DB, 0x05BC), "pointed last letter (kaf dagesh) stays"),
        TextCase(unchanged: str(0x05D0, 0x05DB, 0x05BF), "pointed last letter (kaf rafe) stays"),
        TextCase(unchanged: str(0x05D0, 0x05DA, 0x05BC), "final kaf with a mark at the end stays"),
        TextCase(
            str(0x05DA, 0x05BC, 0x05D0), str(0x05DB, 0x05BC, 0x05D0),
            "final kaf with a mark in the middle becomes non-final, mark kept"),
        TextCase(
            str(0x05D0, 0x05DF, 0x05B7, 0x05D1), str(0x05D0, 0x05E0, 0x05B7, 0x05D1),
            "final nun with a mark in the middle becomes non-final, mark kept"),
        TextCase(
            str(0x05D1, 0x05E4, 0x05BF, 0x05E5, 0x05D0), str(0x05D1, 0x05E4, 0x05BF, 0x05E6, 0x05D0),
            "pointed letter then a final letter in the middle"),
        TextCase(unchanged: "abc", "Latin"),
        TextCase(unchanged: "", "empty"),
        TextCase(unchanged: "_", "underscore"),
        TextCase(unchanged: "123", "digits"),
        TextCase(unchanged: "נעץ־זיצונג", "already correct"),
        TextCase(unchanged: "דאטן", "already correct, single word"),
        TextCase("נעצ־דאטנ־נעצ", "נעץ־דאטן־נעץ", "three words"),
        TextCase("א־ב", "א־ב", "single letters that have no final form"),
        TextCase("מ־נ־פ־צ־כ", "ם־ן־ף־ץ־ך", "single non-final letters before maqafs"),
        TextCase("ם־ן־ף־ץ־ך", "ם־ן־ף־ץ־ך", "single final letters stay"),
    ]

    @Test("applyingFinalForms", arguments: finalFormCases)
    func applyingFinalForms(_ c: TextCase) {
        let once = Orthography.applyingFinalForms(c.input)
        expectScalars(once, c.output, c.note)
        // idempotence
        expectScalars(Orthography.applyingFinalForms(once), once, "idempotence: \(c.note)")
    }

    static let pairs: [FinalPair] = [
        FinalPair(name: "kaf", final: "\u{05DA}", nonFinal: "\u{05DB}"),
        FinalPair(name: "mem", final: "\u{05DD}", nonFinal: "\u{05DE}"),
        FinalPair(name: "nun", final: "\u{05DF}", nonFinal: "\u{05E0}"),
        FinalPair(name: "pe", final: "\u{05E3}", nonFinal: "\u{05E4}"),
        FinalPair(name: "tsadi", final: "\u{05E5}", nonFinal: "\u{05E6}"),
    ]

    @Test("each of the five letters, in every position", arguments: pairs)
    func eachFinalLetter(_ p: FinalPair) {
        func check(_ input: String, _ expected: String, _ context: String) {
            let out = Orthography.applyingFinalForms(input)
            expectScalars(out, expected, "\(p.name): \(context)")
            expectScalars(Orthography.applyingFinalForms(out), out, "\(p.name) idempotence: \(context)")
        }
        let a = "\u{05D0}", b = "\u{05D1}", maqaf = "־", gershayim = "\u{05F4}"
        // Word end: the non-final letter becomes final; the final letter stays.
        check(a + p.nonFinal, a + p.final, "non-final at the end")
        check(a + p.final, a + p.final, "final at the end")
        // Not at the end: the final letter becomes non-final; the non-final letter stays.
        check(a + p.final + b, a + p.nonFinal + b, "final in the middle")
        check(a + p.nonFinal + b, a + p.nonFinal + b, "non-final in the middle")
        check(p.final + a, p.nonFinal + a, "final at the start")
        // Every kind of word end.
        check(a + p.nonFinal + maqaf + b, a + p.final + maqaf + b, "before a maqaf")
        check(a + p.nonFinal + "_" + b, a + p.final + "_" + b, "before an underscore")
        check(a + p.nonFinal + "7", a + p.final + "7", "before a digit")
        check(a + p.nonFinal + "x", a + p.final + "x", "before a Latin letter")
        check(a + p.nonFinal + " " + b, a + p.final + " " + b, "before a space")
        check(gershayim + a + p.nonFinal, gershayim + a + p.final, "after a leading gershayim")
        check(a + p.nonFinal + maqaf + b + p.nonFinal, a + p.final + maqaf + b + p.final, "two words")
        // A final letter before a maqaf stays; one before a letter inside the next word is fixed.
        check(a + p.final + maqaf + b + p.final + a, a + p.final + maqaf + b + p.nonFinal + a, "second word")
    }

    // MARK: 4b. Conversion produces final forms

    static let conversionCases: [TextCase] = [
        TextCase("netSession", "נעץ־זיצונג", "tsadi final before a maqaf"),
        TextCase("netData2", "נעץ־דאטן2", "nun final before a digit"),
        TextCase("data_", "דאטן_", "nun final before an underscore"),
        TextCase("name", "נאמען", "non-final nun inside, final nun at the end"),
        TextCase("NavigationStack", "״נאוויגאציע־שטאפל", "non-final nun and tsadi inside, pe non-final"),
        TextCase("dataNet", "דאטן־נעץ", "final nun before a maqaf, final tsadi at the end"),
        TextCase("user", "באניצער", "non-final nun and tsadi inside"),
        TextCase("storage", "שפייכלער", "non-final pe and kaf inside"),
        TextCase("week", str(0x05F0, 0x05D0, 0x05B8, 0x05DA), "final kaf at the end of a pointed word"),
        TextCase("weekData", str(0x05F0, 0x05D0, 0x05B8, 0x05DA, 0x05BE) + "דאטן", "final kaf before a maqaf"),
    ]

    @Test("toYiddish produces final forms", arguments: conversionCases)
    func conversionProducesFinalForms(_ c: TextCase) throws {
        let converter = NameConverter(lexicon: try W02.lexicon("words"))
        let result = converter.toYiddish(c.input)
        expectScalars(result.text, c.output, c.note)
        #expect(result.issues.isEmpty, "\(c.note)")
        for word in YiddishOracle.words(in: result.text) {
            #expect(YiddishOracle.hasCorrectFinalForms(word), "word [\(hexScalars(word))] of \(c.input)")
        }
    }

    /// A tiny lexicon with a word ending in each of the five final letters, so that every
    /// final form is produced by the converter, before every kind of word end.
    static let allFinalsCanonical = """
        format: 1
        tier: canonical
        entries:
          - {yiddish: דורך, english: through, note: placeholder}
          - {yiddish: סכום, english: total, note: placeholder}
          - {yiddish: דאטן, english: data, note: placeholder}
          - {yiddish: סוף, english: end, note: placeholder}
          - {yiddish: נעץ, english: net, note: placeholder}
          - {yiddish: נאמען, english: name, note: placeholder}
        """

    static let allFinalsCases: [TextCase] = [
        TextCase("through", "דורך", "final kaf at the end"),
        TextCase("total", "סכום", "non-final kaf inside, final mem at the end"),
        TextCase("data", "דאטן", "final nun at the end"),
        TextCase("end", "סוף", "final pe at the end"),
        TextCase("net", "נעץ", "non-final nun inside, final tsadi at the end"),
        TextCase("throughData", "דורך־דאטן", "final kaf before a maqaf"),
        TextCase("totalData", "סכום־דאטן", "final mem before a maqaf"),
        TextCase("dataNet", "דאטן־נעץ", "final nun before a maqaf"),
        TextCase("endData", "סוף־דאטן", "final pe before a maqaf"),
        TextCase("netData", "נעץ־דאטן", "final tsadi before a maqaf"),
        TextCase("end_total", "סוף_סכום", "final pe before an underscore"),
        TextCase("net_", "נעץ_", "final tsadi before a trailing underscore"),
        TextCase("through2", "דורך2", "final kaf before a digit"),
        TextCase("total2end", "סכום2סוף", "final mem before a digit, final pe at the end"),
        TextCase("Through", "״דורך", "final kaf after a leading gershayim"),
        TextCase("_end", "_סוף", "final pe after a leading underscore"),
        TextCase("nameEnd", "נאמען־סוף", "non-final nun and mem inside, final nun before a maqaf"),
    ]

    @Test("every final letter, before every kind of word end", arguments: allFinalsCases)
    func everyFinalLetterIsProduced(_ c: TextCase) throws {
        let lexicon = try Lexicon.load(
            canonical: SourceText(text: Self.allFinalsCanonical, file: "canonical.yaml"),
            suggested: W02.emptyTier(.suggested))
        let result = NameConverter(lexicon: lexicon).toYiddish(c.input)
        expectScalars(result.text, c.output, c.note)
        #expect(result.issues.isEmpty, "\(c.note)")
        for word in YiddishOracle.words(in: result.text) {
            #expect(YiddishOracle.hasCorrectFinalForms(word), "word [\(hexScalars(word))] of \(c.input)")
        }
    }

    // MARK: 4c. Property over the whole casing list

    @Test func everyYiddishWordOfTheCasingListHasCorrectFinalForms() throws {
        let converter = NameConverter(lexicon: try W02.lexicon("words"))
        var names = W02_4_CasingRoundTrip.roundTripCases.map(\.english)
        names += W02_4_CasingRoundTrip.untranslatedCases.map(\.english)
        names += W02_4_CasingRoundTrip.ambiguousCases.map(\.english)
        var wordsChecked = 0
        var wordsWithFinalLetter = 0
        for english in names {
            let result = converter.toYiddish(english)
            for word in YiddishOracle.words(in: result.text) {
                wordsChecked += 1
                if scalars(word).contains(where: { [0x05DA, 0x05DD, 0x05DF, 0x05E3, 0x05E5].contains($0) }) {
                    wordsWithFinalLetter += 1
                }
                #expect(
                    YiddishOracle.hasCorrectFinalForms(word),
                    "word [\(hexScalars(word))] of \(english) -> [\(hexScalars(result.text))]")
            }
        }
        // The property must not hold vacuously.
        #expect(wordsChecked >= 40, "only \(wordsChecked) words checked")
        #expect(wordsWithFinalLetter >= 15, "only \(wordsWithFinalLetter) words with a final letter")
    }
}
