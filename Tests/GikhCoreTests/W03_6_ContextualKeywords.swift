// W03.6: contextual keywords used as names, where Swift allows it, are handled as Swift handles
// them: the lexer converts every table word, swift-syntax decides keyword or name.
// Plan: docs/w03-test-plan.md section 7. Fixture: Tests/Fixtures/W03/corpus/contextual.*.

import Testing
import GikhCore

@Suite struct W03_6_ContextualKeywords {

    // MARK: 7.1 The `contextual` fixture

    @Test func theLexerOutputIsExactlyTheExpectedText() throws {
        let input = try W03.fixture("corpus/contextual.gikh")
        let expected = try W03.fixture("corpus/contextual.expected")
        expectScalars(try W03.lexDecoded(input).output, expected, "lexer output")
        expectScalars(try W03.parseDecoded(input).lexed.output, expected, "parsed.lexed.output")
    }

    @Test func swiftSyntaxParsesItWithNoErrors() throws {
        let parsed = try W03.parseDecoded(try W03.fixture("corpus/contextual.gikh"))
        #expect(parsed.diagnostics.isEmpty, "\(parsed.diagnostics.map { "\($0.position): \($0.message)" })")
    }

    @Test func everyNameHasExactlyTheExpectedRoleAndKeywordSpelling() throws {
        let parsed = try W03.parseDecoded(try W03.fixture("corpus/contextual.gikh"))
        let expected = try W03.expectedRoles("corpus/contextual.roles")
        let actual = parsed.names.map { W03.render($0) }
        #expect(actual.count == expected.count)
        #expect(actual == expected)
    }

    @Test func theKeywordUsesAreExactlyTheExpectedOnes() throws {
        let parsed = try W03.parseDecoded(try W03.fixture("corpus/contextual.gikh"))
        let expected = try W03.expectedKeywords("corpus/contextual.keywords")
        let actual = parsed.keywords.map { W03.render($0) }
        #expect(!expected.isEmpty)
        #expect(actual.count == expected.count)
        #expect(actual == expected)
    }

    /// Every converted token is accounted for exactly once: as a name with that keyword spelling,
    /// or as a keyword use with that English spelling, never as both. Also for the whole corpus.
    @Test(arguments: W03.corpusNames)
    func everyConvertedTokenIsAKeywordUseOrAName(name: String) throws {
        let parsed = try W03.parseDecoded(try W03.fixture("corpus/\(name).gikh"))
        let converted = parsed.lexed.tokens.filter { $0.keywordSpelling != nil }
        #expect(!converted.isEmpty)
        for token in converted {
            let spelling = token.keywordSpelling ?? ""
            let asName = parsed.names.filter { $0.range == token.range && $0.keywordSpelling == spelling }
            let asKeyword = parsed.keywords.filter { $0.range == token.range && $0.english == spelling }
            #expect(
                asName.count + asKeyword.count == 1,
                "\(name): \(fp(token)) is \(asName.count) name(s) and \(asKeyword.count) keyword use(s)")
        }
        // Nothing else: no name with a spelling and no keyword use for an unconverted token.
        let namesWithSpelling = parsed.names.filter { $0.keywordSpelling != nil }.count
        #expect(
            namesWithSpelling + parsed.keywords.count == converted.count,
            "\(name): \(namesWithSpelling) converted names + \(parsed.keywords.count) keyword uses != \(converted.count) converted tokens")
        for use in parsed.keywords {
            let token = parsed.lexed.tokens.first { $0.range == use.range }
            #expect(token != nil, "\(name): keyword use at \(use.range) is no token")
            if let token {
                #expect(token.keywordSpelling == use.english)
                expectScalars(use.text, token.text, "\(name): keyword use text")
            }
        }
        // A `#` keyword is always a keyword use, never a name.
        for token in parsed.lexed.tokens where token.kind == .poundKeyword {
            #expect(parsed.keywords.contains { $0.range == token.range }, "\(name): \(fp(token))")
        }
    }

    // MARK: 7.2 Where Swift does not allow it

    @Test func aKeywordWordCannotBeAVariableName() throws {
        // `let for = 1` is an error in Swift, and the lexer made it exactly that.
        let parsed = try W03.parse("לאז פאר = 1\n")
        expectScalars(parsed.lexed.output, "let for = 1\n", "lexed.output")
        #expect(!parsed.diagnostics.isEmpty)
        if let first = parsed.diagnostics.first {
            #expect(fp(first.position) == fp(pos(4, 7, 1, 5)), "start of פאר")
            #expect(!first.message.isEmpty)
        }
    }

    @Test func aBackquotedKeywordWordIsAName() throws {
        let parsed = try W03.parse("לאז `פאר` = 1\n")
        expectScalars(parsed.lexed.output, "let `for` = 1\n", "lexed.output")
        #expect(parsed.diagnostics.isEmpty, "\(parsed.diagnostics.map { "\($0.position): \($0.message)" })")
        let expected = [
            W03.render(line: 1, role: .value, occurrence: .declaration, keyword: "for", name: "`פאר`")
        ]
        #expect(parsed.names.map { W03.render($0) } == expected)
    }

    @Test func aWordSharedWithAKeywordBehavesLikeTheKeyword() throws {
        // `before` shares פאר with `for` (the sharedYiddish issue): in Mode B the word is `for`.
        let build = try W03.build()
        let shared = build.issues.filter {
            if case .sharedYiddish = $0 { return true } else { return false }
        }
        #expect(shared.map { fp($0) } == [fp(W03ExpectedTable.issues[15])])
        #expect(build.table.english(forYiddish: "פאר") == "for")
        let lexed = try W03.lex("פאר")
        #expect(lexed.tokens.count == 1)
        #expect(lexed.tokens.first?.keywordSpelling == "for")
        expectScalars(lexed.output, "for", "lexed.output")
    }
}
