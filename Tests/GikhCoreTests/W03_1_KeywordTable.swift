// W03.1: every keyword in the keyword table converts Yiddish -> English and back; the table is
// generated from the lexicon: adding a keyword to a fixture lexicon changes the generated table.
// Plan: docs/w03-test-plan.md section 2. Lexicon: Tests/Fixtures/W03/lexicon. Table T: plan 1.2.

import Testing
import GikhCore

// MARK: - The expected issues of T (plan 1.2), in order

extension W03ExpectedTable {
    private static func missing(_ keyword: String, _ words: String...) -> KeywordIssue {
        .noRow(keyword: keyword, reasons: (words.isEmpty ? [keyword] : words).map { .untranslated(word: $0) })
    }

    /// The 66 issues of the fixture lexicon, in order.
    static let issues: [KeywordIssue] = [
        missing("borrowing"),
        missing("consuming"),
        missing("deinit"),
        missing("fileprivate"),
        missing("inout"),
        missing("internal"),
        missing("nonisolated"),
        missing("open"),
        missing("operator"),
        missing("precedencegroup"),
        missing("public"),
        missing("rethrows"),
        missing("subscript"),
        missing("defer"),
        missing("fallthrough"),
        .sharedYiddish(
            keyword: "for", yiddish: "פאר",
            entries: [ref(.suggested, "suggested.yaml", 7, "פאר", "before", nil)]),
        missing("repeat"),
        missing("while"),
        missing("as"),
        missing("is"),
        missing("super"),
        missing("#available", "available"),
        missing("#colorLiteral", "color", "Literal"),
        missing("#elseif", "elseif"),
        missing("#fileLiteral", "file", "Literal"),
        missing("#imageLiteral", "image", "Literal"),
        missing("#keyPath", "key", "Path"),
        missing("#selector", "selector"),
        missing("#sourceLocation", "source", "Location"),
        missing("#unavailable", "unavailable"),
        missing("associativity"),
        missing("convenience"),
        .noRow(
            keyword: "didSet",
            reasons: [
                .ambiguous(
                    word: "did",
                    candidates: [
                        ref(.suggested, "suggested.yaml", 5, "האט", "did", "past"),
                        ref(.suggested, "suggested.yaml", 6, "געטאן", "did", "performed"),
                    ])
            ]),
        missing("dynamic"),
        missing("final"),
        missing("indirect"),
        missing("infix"),
        missing("lazy"),
        missing("left"),
        missing("none"),
        missing("nonmutating"),
        missing("optional"),
        missing("override"),
        missing("package"),
        missing("postfix"),
        missing("precedence"),
        missing("prefix"),
        missing("required"),
        missing("right"),
        missing("unowned"),
        missing("weak"),
        missing("actor"),
        missing("assignment"),
        missing("consume"),
        missing("copy"),
        missing("discard"),
        missing("distributed"),
        missing("each"),
        missing("higherThan", "higher", "Than"),
        missing("isolated"),
        missing("lowerThan", "lower", "Than"),
        missing("macro"),
        missing("nonsending"),
        missing("safe"),
        missing("sending"),
        missing("unsafe"),
    ]

    static func keyword(of issue: KeywordIssue) -> String {
        switch issue {
        case .noRow(let keyword, _): return keyword
        case .sharedYiddish(let keyword, _, _): return keyword
        }
    }

    /// `issues` with the issue of `keyword` removed.
    static func issues(without keyword: String) -> [KeywordIssue] {
        Self.issues.filter { Self.keyword(of: $0) != keyword }
    }

    /// `issues` with `issue` inserted directly after the issue of `keyword`.
    static func issues(inserting issue: KeywordIssue, after keyword: String) throws -> [KeywordIssue] {
        guard let index = Self.issues.firstIndex(where: { Self.keyword(of: $0) == keyword }) else {
            throw W03Failure("no issue for \(keyword)")
        }
        var result = Self.issues
        result.insert(issue, at: index + 1)
        return result
    }

    /// `rows` with `row` inserted directly after the row of `english`.
    static func rows(inserting row: KeywordRow, after english: String) throws -> [KeywordRow] {
        guard let index = Self.rows.firstIndex(where: { $0.english == english }) else {
            throw W03Failure("no row for \(english)")
        }
        var result = Self.rows
        result.insert(row, at: index + 1)
        return result
    }
}

@Suite struct W03_1_KeywordTable {

    // MARK: 2.1 The generated table

    @Test func theFixtureLexiconLoadsAsThePlanDescribes() throws {
        let lexicon = try W03.lexicon()
        #expect(lexicon.conflicts.isEmpty)
        #expect(lexicon.entries.count == 49)
        #expect(lexicon.entries.filter { $0.tier == .canonical }.count == 45)
        #expect(lexicon.entries.filter { $0.tier == .suggested }.count == 4)
        #expect(lexicon.candidates.count == 1)
    }

    @Test func generatedRowsAreExactlyTheFiftyOfThePlanInOrder() throws {
        let build = try W03.build()
        #expect(build.table.rows.count == 50)
        #expect(build.table.rows.map { fp($0) } == W03ExpectedTable.rows.map { fp($0) })
    }

    @Test func generatedIssuesAreExactlyTheSixtyFiveOfThePlanInOrder() throws {
        let build = try W03.build()
        #expect(W03ExpectedTable.issues.count == 66)
        #expect(build.issues.count == 66)
        #expect(build.issues.map { fp($0) } == W03ExpectedTable.issues.map { fp($0) })
    }

    @Test func everySwiftKeywordHasExactlyOneRowOrOneIssue() throws {
        let build = try W03.build()
        var seen: [String] = build.table.rows.map(\.english)
        seen += build.issues.map { W03ExpectedTable.keyword(of: $0) }
        #expect(seen.count == 116)  // 50 rows + 66 issues: `for` has both a row and an issue
        #expect(Set(seen).count == 115)
        #expect(Set(seen) == Set(SwiftKeywords.all))
    }

    @Test func theListOfSwiftKeywordsIsPinned() {
        let all = SwiftKeywords.all
        #expect(all.count == 115)
        #expect(Set(all).count == 115)
        #expect(all.first == "associatedtype")
        #expect(all.last == "unsafe")
    }

    @Test func candidatesDoNotCount() throws {
        // `while` exists only as a candidate (בשעת), so it has no row and a noRow issue.
        let lexicon = try W03.lexicon()
        #expect(lexicon.candidates.map { fp($0.yiddish) } == [fp("בשעת")])
        let build = try W03.build(lexicon)
        #expect(!build.table.rows.contains { $0.english == "while" })
        let whileIssues = build.issues.filter { W03ExpectedTable.keyword(of: $0) == "while" }
        #expect(whileIssues.map { fp($0) } == [fp(KeywordIssue.noRow(keyword: "while", reasons: [.untranslated(word: "while")]))])
        #expect(build.table.english(forYiddish: "בשעת") == nil)
    }

    // MARK: 2.2 Every row converts both ways

    struct RowCase: Sendable, CustomTestStringConvertible {
        let index: Int
        let english: String
        var testDescription: String { english }
    }

    static let rowCases: [RowCase] = W03ExpectedTable.rows.enumerated().map {
        RowCase(index: $0.offset, english: $0.element.english)
    }

    @Test(arguments: W03_1_KeywordTable.rowCases)
    func everyRowConvertsInBothDirections(row: RowCase) throws {
        let table = try W03.table()
        try #require(table.rows.count == W03ExpectedTable.rows.count)
        let r = table.rows[row.index]
        let expected = W03ExpectedTable.rows[row.index]
        #expect(fp(r) == fp(expected))

        // Yiddish -> English: one token, a keyword.
        let lexed = try ModeBLexer(keywords: table).lex(r.yiddish)
        try #require(lexed.tokens.count == 1, "\(r.english) lexes to \(lexed.tokens.count) tokens")
        let token = lexed.tokens[0]
        #expect(token.kind == (r.english.hasPrefix("#") ? .poundKeyword : .word))
        expectScalars(token.text, r.yiddish, "token text")
        expectScalars(token.output, r.english, "token output")
        #expect(token.keywordSpelling.map { fp($0) } == fp(r.english))
        expectScalars(lexed.output, r.english, "lexed output")

        // The table's lookups, both ways.
        #expect(table.english(forYiddish: r.yiddish).map { fp($0) } == fp(r.english))
        let back = table.yiddish(forEnglish: r.english)
        #expect(back != nil)
        if let back { expectScalars(back, r.yiddish, "yiddish(forEnglish:)") }
    }

    @Test func lookupsOfWordsThatAreNotKeywordsGiveNil() throws {
        let table = try W03.table()
        #expect(table.english(forYiddish: "ארט") == nil)
        #expect(table.english(forYiddish: "") == nil)
        #expect(table.yiddish(forEnglish: "Locale") == nil)
        #expect(table.yiddish(forEnglish: "") == nil)
        // English lookups are exact: case matters (`Self` and `self` are two rows).
        #expect(table.yiddish(forEnglish: "FUNC") == nil)
        #expect(table.yiddish(forEnglish: "self") != nil)
        #expect(table.yiddish(forEnglish: "Self") != nil)
        let lower = table.yiddish(forEnglish: "self")
        let upper = table.yiddish(forEnglish: "Self")
        if let lower, let upper { #expect(scalars(lower) != scalars(upper)) }
    }

    /// At token level, for every corpus fixture: a token with a keyword spelling is the Yiddish of
    /// that spelling, and a whole word that is a table key is converted.
    @Test(arguments: W03.corpusNames)
    func everyKeywordTokenOfTheCorpusMatchesTheTableBothWays(name: String) throws {
        let table = try W03.table()
        let lexed = try ModeBLexer(keywords: table).lex(try W03.fixture("corpus/\(name).gikh"))
        var converted = 0
        for token in lexed.tokens {
            let inner = Self.unbackticked(token)
            if let spelling = token.keywordSpelling {
                converted += 1
                #expect(token.kind == .word || token.kind == .poundKeyword, "\(fp(token))")
                let yiddish = table.yiddish(forEnglish: spelling)
                #expect(yiddish != nil, "\(fp(token)): no row for its spelling")
                if let yiddish { expectScalars(inner, yiddish, "yiddish(forEnglish: \(spelling))") }
                expectScalars(table.english(forYiddish: inner) ?? "", spelling, "english(forYiddish:)")
            }
            if token.kind == .word || token.kind == .poundKeyword {
                if let english = table.english(forYiddish: inner) {
                    #expect(
                        token.keywordSpelling.map { fp($0) } == fp(english),
                        "\(fp(token)): a table key was not converted")
                    let wanted = token.text.unicodeScalars.first?.value == 0x60 ? "`\(english)`" : english
                    expectScalars(token.output, wanted, "output of \(fp(token))")
                } else {
                    #expect(token.keywordSpelling == nil, "\(fp(token)): converted although not a table key")
                }
            }
        }
        #expect(converted > 0, "\(name) contains no keyword at all")
    }

    /// The text of a word token between its backticks, else the text itself.
    static func unbackticked(_ token: ModeBToken) -> String {
        let s = Array(token.text.unicodeScalars)
        if token.kind == .word, s.count >= 2, s.first!.value == 0x60, s.last!.value == 0x60 {
            return String(String.UnicodeScalarView(s[1..<(s.count - 1)]))
        }
        return token.text
    }

    // MARK: 2.3 Adding to the fixture lexicon changes the table

    @Test func addingWhileAsAKeywordAddsItsRow() throws {
        let canonical = W03.appending(
            "  - {yiddish: בשעת, english: while, keyword: true, note: placeholder}",
            to: try W03.lexiconText("canonical.yaml"))
        let build = try W03.build(try W03.lexicon(canonical: canonical))
        let rows = try W03ExpectedTable.rows(
            inserting: KeywordRow(english: "while", yiddish: "בשעת", tier: .canonical), after: "where")
        let issues = W03ExpectedTable.issues(without: "while")
        #expect(rows.count == 51)
        #expect(issues.count == 65)
        #expect(build.table.rows.map { fp($0) } == rows.map { fp($0) })
        #expect(build.issues.map { fp($0) } == issues.map { fp($0) })
    }

    @Test func addingAWordForElseifAddsTheHashElseifRow() throws {
        let canonical = W03.appending(
            "  - {yiddish: אדער, english: elseif, note: placeholder}", to: try W03.lexiconText("canonical.yaml"))
        let build = try W03.build(try W03.lexicon(canonical: canonical))
        let rows = try W03ExpectedTable.rows(
            inserting: KeywordRow(english: "#elseif", yiddish: "#אדער", tier: .canonical), after: "#else")
        let issues = W03ExpectedTable.issues(without: "#elseif")
        #expect(rows.count == 51)
        #expect(issues.count == 65)
        #expect(build.table.rows.map { fp($0) } == rows.map { fp($0) })
        #expect(build.issues.map { fp($0) } == issues.map { fp($0) })
    }

    @Test func deletingGetRemovesItsRowAndReportsIt() throws {
        let original = try W03.lexiconText("canonical.yaml")
        let line28 = W03.linesKeepingEnds(original)[27]
        #expect(line28.contains("english: get,"), "line 28 of canonical.yaml should be the `get` entry")
        let build = try W03.build(try W03.lexicon(canonical: try W03.deletingLine(28, from: original)))
        let rows = W03ExpectedTable.rows.filter { $0.english != "get" }
        let issues = try W03ExpectedTable.issues(
            inserting: .noRow(keyword: "get", reasons: [.untranslated(word: "get")]), after: "final")
        #expect(rows.count == 49)
        #expect(issues.count == 67)
        #expect(build.table.rows.map { fp($0) } == rows.map { fp($0) })
        #expect(build.issues.map { fp($0) } == issues.map { fp($0) })
        // Directly before `indirect`'s issue, as the plan says.
        if let index = build.issues.firstIndex(where: { W03ExpectedTable.keyword(of: $0) == "get" }) {
            #expect(W03ExpectedTable.keyword(of: build.issues[index - 1]) == "final")
            #expect(W03ExpectedTable.keyword(of: build.issues[index + 1]) == "indirect")
        } else {
            Issue.record("no issue for get")
        }
    }

    @Test func twoSensesOfWillMakeWillSetAmbiguous() throws {
        let original = try W03.lexiconText("suggested.yaml")
        let changed = try W03.replacingLine(
            4, with: "  - {yiddish: וועט, english: will, sense: future, note: placeholder}", in: original)
        let suggested = W03.appending(
            "  - {yiddish: ווילן, english: will, sense: want, note: placeholder}", to: changed)
        let build = try W03.build(try W03.lexicon(suggested: suggested))
        let ambiguous = KeywordIssue.noRow(
            keyword: "willSet",
            reasons: [
                .ambiguous(
                    word: "will",
                    candidates: [
                        ref(.suggested, "suggested.yaml", 4, "וועט", "will", "future"),
                        ref(.suggested, "suggested.yaml", 9, "ווילן", "will", "want"),
                    ])
            ])
        let rows = W03ExpectedTable.rows.filter { $0.english != "willSet" }
        let issues = try W03ExpectedTable.issues(inserting: ambiguous, after: "weak")
        #expect(rows.count == 49)
        #expect(issues.count == 67)
        #expect(build.table.rows.map { fp($0) } == rows.map { fp($0) })
        #expect(build.issues.map { fp($0) } == issues.map { fp($0) })
    }

    // MARK: 2.4 Exact scalars (task 0029)

    @Test func aPresentationFormIsNotThePointedKeywordWord() throws {
        let table = try W03.table()
        // throw's word with U+FB2E in place of U+05D0 U+05B7: a name, not `throw`.
        let variant = "\u{05D5}\u{05D5}\u{FB2E}\u{05E8}\u{05E3}"
        let lexed = try ModeBLexer(keywords: table).lex(variant)
        try #require(lexed.tokens.count == 1)
        #expect(lexed.tokens[0].kind == .word)
        #expect(lexed.tokens[0].keywordSpelling == nil)
        expectScalars(lexed.tokens[0].output, variant, "output")
        expectScalars(lexed.output, variant, "lexed output")
        #expect(table.english(forYiddish: variant) == nil)

        // The real one (letters then U+05B7) is the keyword.
        let real = "\u{05D5}\u{05D5}\u{05D0}\u{05B7}\u{05E8}\u{05E3}"
        #expect(table.english(forYiddish: real) == "throw")
    }

    @Test func rowsWithCanonicallyEquivalentYiddishAreNotDuplicates() throws {
        let table = try KeywordTable(rows: [
            KeywordRow(english: "if", yiddish: "\u{05D0}\u{05B7}", tier: .canonical),
            KeywordRow(english: "else", yiddish: "\u{FB2E}", tier: .canonical),
        ])
        #expect(table.rows.count == 2)
        #expect(table.english(forYiddish: "\u{FB2E}") == "else")
        #expect(table.english(forYiddish: "\u{05D0}\u{05B7}") == "if")
    }

    // MARK: 2.5 Errors

    @Test func aKeywordEntryWithANonKeywordEnglishWordIsRejected() throws {
        let canonical = W03.appending(
            "  - {yiddish: אייגנשאפט, english: property, keyword: true, note: placeholder}",
            to: try W03.lexiconText("canonical.yaml"))
        let lexicon = try W03.lexicon(canonical: canonical)
        expectTableError(
            .notASwiftKeyword(ref(.canonical, "canonical.yaml", 50, "אייגנשאפט", "property"))
        ) { try KeywordTable.generate(from: lexicon) }
    }

    @Test func aKeywordEntryForAHashOrCompoundSpellingIsRejected() throws {
        let canonical = W03.appending(
            "  - {yiddish: אדער, english: elseif, keyword: true, note: placeholder}",
            to: try W03.lexiconText("canonical.yaml"))
        let lexicon = try W03.lexicon(canonical: canonical)
        expectTableError(
            .notASwiftKeyword(ref(.canonical, "canonical.yaml", 50, "אדער", "elseif"))
        ) { try KeywordTable.generate(from: lexicon) }
    }

    @Test func twoKeywordEntriesForOneEnglishWordConflict() throws {
        let canonical = W03.appending(
            "  - {yiddish: באשטימען, english: set, sense: value, keyword: true, note: placeholder}",
            to: try W03.lexiconText("canonical.yaml"))
        let lexicon = try W03.lexicon(canonical: canonical)
        expectTableError(
            .conflictingKeywordEntries(
                first: ref(.canonical, "canonical.yaml", 29, "שטעל", "set", "assign"),
                second: ref(.canonical, "canonical.yaml", 50, "באשטימען", "set", "value"))
        ) { try KeywordTable.generate(from: lexicon) }
    }

    @Test func twoKeywordsWithTheSameYiddishAreADuplicate() throws {
        let canonical = W03.appending(
            "  - {yiddish: אין, english: inout, keyword: true, note: placeholder}",
            to: try W03.lexiconText("canonical.yaml"))
        let lexicon = try W03.lexicon(canonical: canonical)
        // `inout` comes before `in` in SwiftKeywords.all, so it is the first row.
        expectTableError(
            .duplicateYiddish(
                first: KeywordRow(english: "inout", yiddish: "אין", tier: .canonical),
                second: KeywordRow(english: "in", yiddish: "אין", tier: .canonical))
        ) { try KeywordTable.generate(from: lexicon) }
    }

    @Test func initKeepsTheOrderItIsGivenWhenReportingADuplicate() {
        let inRow = KeywordRow(english: "in", yiddish: "אין", tier: .canonical)
        let inoutRow = KeywordRow(english: "inout", yiddish: "אין", tier: .canonical)
        expectTableError(.duplicateYiddish(first: inRow, second: inoutRow)) {
            try KeywordTable(rows: [inRow, inoutRow])
        }
        expectTableError(.duplicateYiddish(first: inoutRow, second: inRow)) {
            try KeywordTable(rows: [inoutRow, inRow])
        }
    }

    // MARK: 2.6 Dictionary 1

    @Test func dictionaryOneIsTheTableAsData() throws {
        let table = try W03.table()
        let entries = table.dictionaryEntries
        #expect(entries.count == 50)
        let expected = W03ExpectedTable.rows.map { row in
            DictionaryEntry(
                dictionary: .keywords, namespace: .keywords,
                english: Signature(baseName: row.english, argumentLabels: nil),
                yiddish: Signature(baseName: row.yiddish, argumentLabels: nil), location: nil)
        }
        #expect(entries.map { fp($0) } == expected.map { fp($0) })
    }

    @Test func dictionaryOneFormsAStrictMapAndPassesTheLexiconCheck() throws {
        let lexicon = try W03.lexicon()
        let table = try W03.build(lexicon).table
        _ = try NameMap(entries: table.dictionaryEntries)
        let missing = LexiconCheck.missingWords(in: table.dictionaryEntries, lexicon: lexicon)
        #expect(missing.map { fp($0) } == [], "words used by the keyword table but not in the lexicon")
    }

    // MARK: 2.7 The compiled-table source

    @Test func theCompiledSourceIsByteForByteTheSpecifiedText() throws {
        let canonical = W03.tierText(
            .canonical,
            [
                "{yiddish: פונקציע, english: func, keyword: true, note: placeholder}",
                "{yiddish: זיך, english: self, keyword: true, note: placeholder}",
            ])
        let suggested = W03.tierText(
            .suggested, ["{yiddish: אויב, english: if, keyword: true, note: placeholder}"])
        let candidates = W03.tierText(.candidates, [])
        let lexicon = try W03.lexicon(canonical: canonical, suggested: suggested, candidates: candidates)
        let source = try W03.build(lexicon).table.swiftSource()

        let expected =
            [
                ##"// GENERATED by `gikh lexicon --keyword-table`. Do not edit."##,
                ##"// Dictionary 1, built from the canonical and suggested tiers (docs/mode-b-lexer.md)."##,
                ##""##,
                ##"extension KeywordTable {"##,
                ##"    static let compiledRows: [KeywordRow] = ["##,
                ##"        KeywordRow(english: "func", yiddish: "\u{05E4}\u{05D5}\u{05E0}\u{05E7}\u{05E6}\u{05D9}\u{05E2}", tier: .canonical),"##,
                ##"        KeywordRow(english: "if", yiddish: "\u{05D0}\u{05D5}\u{05D9}\u{05D1}", tier: .suggested),"##,
                ##"        KeywordRow(english: "self", yiddish: "\u{05D6}\u{05D9}\u{05DA}", tier: .canonical),"##,
                ##"        KeywordRow(english: "Self", yiddish: "\u{05F4}\u{05D6}\u{05D9}\u{05DA}", tier: .canonical),"##,
                ##"        KeywordRow(english: "#if", yiddish: "\u{0023}\u{05D0}\u{05D5}\u{05D9}\u{05D1}", tier: .suggested),"##,
                ##"    ]"##,
                ##"}"##,
            ].joined(separator: "\n") + "\n"
        expectScalars(source, expected, "swiftSource()")
    }

    @Test func theCompiledSourceOfNoRowsIsTheShortForm() throws {
        let source = try KeywordTable(rows: []).swiftSource()
        let expected =
            [
                ##"// GENERATED by `gikh lexicon --keyword-table`. Do not edit."##,
                ##"// Dictionary 1, built from the canonical and suggested tiers (docs/mode-b-lexer.md)."##,
                ##""##,
                ##"extension KeywordTable {"##,
                ##"    static let compiledRows: [KeywordRow] = []"##,
                ##"}"##,
            ].joined(separator: "\n") + "\n"
        expectScalars(source, expected, "swiftSource() of an empty table")
    }

    @Test func theCompiledSourceIsPureASCIIAndDeterministic() throws {
        let table = try W03.table()
        let first = table.swiftSource()
        let second = table.swiftSource()
        expectScalars(first, second, "second call")
        #expect(first.unicodeScalars.allSatisfy { $0.value < 0x80 }, "the generated file must be pure ASCII")
        #expect(first.hasSuffix("}\n"))
        #expect(!first.unicodeScalars.contains { $0.value == 0x0D })
        // One KeywordRow line per row, in row order.
        let rowLines = first.split(separator: "\n").filter { $0.contains("KeywordRow(english:") }
        #expect(rowLines.count == 50)
    }
}
