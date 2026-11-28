// W03.5: for the fixture corpus, swift-syntax parses the converted text with no errors, and every
// name's syntactic role matches the fixture's expected roles.
// Plan: docs/w03-test-plan.md section 6. Fixtures: Tests/Fixtures/W03/corpus (`X.gikh`,
// `X.expected`, `X.roles`). The roles are exact: same count, same order, same positions, so a
// missing or an extra name fails.

import Testing
import GikhCore

@Suite struct W03_5_Corpus {

    @Test(arguments: W03.roleCorpusNames)
    func theLexerOutputIsExactlyTheExpectedText(name: String) throws {
        let input = try W03.fixture("corpus/\(name).gikh")
        let expected = try W03.fixture("corpus/\(name).expected")
        let lexed = try W03.lexDecoded(input)
        expectScalars(lexed.output, expected, "\(name): lexer output")
        let parsed = try W03.parseDecoded(input)
        expectScalars(parsed.lexed.output, expected, "\(name): parsed.lexed.output")
        expectScalars(parsed.lexed.source, input, "\(name): parsed.lexed.source")
    }

    @Test(arguments: W03.roleCorpusNames)
    func swiftSyntaxParsesTheConvertedTextWithNoErrors(name: String) throws {
        let parsed = try W03.parseDecoded(try W03.fixture("corpus/\(name).gikh"))
        #expect(
            parsed.diagnostics.isEmpty,
            "\(name): \(parsed.diagnostics.map { "\($0.position): \($0.message)" })")
    }

    @Test(arguments: W03.roleCorpusNames)
    func everyNameHasExactlyTheExpectedRole(name: String) throws {
        let parsed = try W03.parseDecoded(try W03.fixture("corpus/\(name).gikh"))
        let expected = try W03.expectedRoles("corpus/\(name).roles")
        let actual = parsed.names.map { W03.render($0) }
        #expect(!expected.isEmpty, "\(name).roles has no names")
        #expect(actual.count == expected.count, "\(name): \(actual.count) names, expected \(expected.count)")
        #expect(actual == expected, "\(name): names (line role occurrence keyword text) differ")
    }

    /// Every name is a `word` token of the Mode B source with the same text and range, and the
    /// names are in source order without repeats (ML 8.3).
    @Test(arguments: W03.corpusNames)
    func everyNameIsAWordTokenOfTheSource(name: String) throws {
        let parsed = try W03.parseDecoded(try W03.fixture("corpus/\(name).gikh"))
        let words = parsed.lexed.tokens.filter { $0.kind == .word }
        for use in parsed.names {
            let match = words.first { $0.range == use.range }
            #expect(match != nil, "\(name): name \(fp(use.text)) at \(use.range) is not a word token")
            if let match {
                expectScalars(use.text, match.text, "\(name): text of the name at \(use.range)")
                #expect(
                    use.keywordSpelling.map { fp($0) } == match.keywordSpelling.map { fp($0) },
                    "\(name): keywordSpelling of \(fp(use.text))")
            }
        }
        let starts = parsed.names.map(\.range.start.offset)
        #expect(starts == starts.sorted(), "\(name): names are not in source order")
        #expect(Set(starts).count == starts.count, "\(name): a token is named twice")
    }
}
