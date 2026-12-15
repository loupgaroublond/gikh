// Task 0197 at the level of `BToC.transpile`, with W09's fixture dictionaries and the compiled
// keyword table of this build (every keyword's Yiddish is read from it, none is written here; the
// other names are single letters). A label inside a
// compound name is a name: Mode C keeps the Mode B word, the map entry is `name`, nothing is a
// fallback, and C→B gives the text back.

import GikhCore
import Testing

@Suite struct T0197_2_KeywordLabelRules {

    static func transpile(_ modeB: String) throws -> ModeCFile {
        var dictionaries = try W09.dictionaries()
        dictionaries.keywords = KeywordTable.compiled
        return try W09.transpile(modeB, dictionaries: dictionaries)
    }

    /// C→B of B→C gives the Mode B text back (as `W09.expectRoundTrip`, with the compiled table).
    static func expectRoundTrip(
        _ file: ModeCFile, _ modeB: String, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: KeywordTable.compiled)
        let original = try ModeBFormatter.format(modeB, spellings: .none).text
        #expect(Array(back.utf8) == Array(original.utf8), "C→B of B→C", sourceLocation: sourceLocation)
    }

    /// Mode B: `let ק = א.ב(w:ג:w:)` and `let ל = ב(w:)`, w the Yiddish of `english`.
    static func check(_ english: String, sourceLocation: Testing.SourceLocation = #_sourceLocation) throws {
        let table = KeywordTable.compiled
        let word = try #require(table.yiddish(forEnglish: english), sourceLocation: sourceLocation)
        let letWord = try #require(table.yiddish(forEnglish: "let"), sourceLocation: sourceLocation)
        let modeB = "\(letWord) ק = א.ב(\(word):ג:\(word):)\n\(letWord) ל = ב(\(word):)\n"
        let file = try Self.transpile(modeB)
        W09.expectCodeLines(file, "let ק = א.ב(\(word):ג:\(word):)\nlet ל = ב(\(word):)\n", sourceLocation: sourceLocation)
        W09.expectNoRewrite(file, sourceLocation: sourceLocation)
        #expect(file.fallbacks.isEmpty, sourceLocation: sourceLocation)
        let labels = file.sourceMap.entries.filter { W08R.sameScalars($0.gikhText, word) }
        #expect(labels.count == 3, "\(english): \(labels.map(W09.render))", sourceLocation: sourceLocation)
        #expect(
            labels.allSatisfy { $0.kind == .name && W08R.sameScalars($0.swiftText, word) },
            "\(english): \(labels.map(W09.render))", sourceLocation: sourceLocation)
        W09.expectMapInvariants(file, modeB, sourceLocation: sourceLocation)
        try Self.expectRoundTrip(file, modeB, sourceLocation: sourceLocation)
    }

    // MARK: the defect (fails today)

    @Test(arguments: T0197Labels.reserved.filter { $0 != "let" }) func aReservedWordInACompoundNameIsAName(_ english: String) throws {
        try Self.check(english)
    }

    /// `let` itself: the two statements begin with the keyword, which stays a keyword.
    @Test func theWordOfLetInACompoundNameIsAName() throws {
        let table = KeywordTable.compiled
        let word = try #require(table.yiddish(forEnglish: "let"))
        let modeB = "\(word) ק = א.ב(\(word):)\n"
        let file = try Self.transpile(modeB)
        W09.expectCodeLines(file, "let ק = א.ב(\(word):)\n")
        W09.expectNoRewrite(file)
        try Self.expectRoundTrip(file, modeB)
    }

    // MARK: controls (pass today and must keep passing)

    @Test(arguments: T0197Labels.contextual) func control_aContextualWordInACompoundNameIsAName(_ english: String) throws {
        try Self.check(english)
    }

    /// The same words as the labels of a declaration and of a call are names, and the keyword
    /// uses beside them are keywords.
    @Test(arguments: ["in", "for", "default", "where", "is", "if"]) func control_declarationAndCall(_ english: String) throws {
        let table = KeywordTable.compiled
        let word = try #require(table.yiddish(forEnglish: english))
        let function = try #require(table.yiddish(forEnglish: "func"))
        let letWord = try #require(table.yiddish(forEnglish: "let"))
        let modeB = "\(function) ב(\(word) א: ״ג) {}\n\(letWord) ק = ב(\(word): 1)\n"
        let file = try Self.transpile(modeB)
        W09.expectCodeLines(file, "func ב(\(word) א: ״ג) {}\nlet ק = ב(\(word): 1)\n")
        W09.expectNoRewrite(file)
        try Self.expectRoundTrip(file, modeB)
    }
}
