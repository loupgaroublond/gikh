// W04.5: a compiler diagnostic is reported at the `.gikh` position with the Yiddish names.
// Plan: docs/w04-test-plan.md section 6.1 (the rewriter). The map is the one of `sourcemap`
// (plan 4.2), T is the fixture keyword table. Lines are compared by scalars.

import Testing
import GikhCore

@Suite struct W04_5_Diagnostics {

    static let p = "/fixtures/sourcemap.gikh"

    static func rewriter() throws -> DiagnosticRewriter {
        DiagnosticRewriter(sourceMaps: [try W04.transpile("sourcemap").sourceMap], keywords: try W04.table())
    }

    struct RewriteCase: Sendable, CustomTestStringConvertible {
        let label: String
        let input: String
        let output: String
        var testDescription: String { label }
    }

    static func r(_ label: String, _ input: String, _ output: String) -> RewriteCase {
        RewriteCase(label: label, input: input, output: output)
    }

    static let rewriteCases: [RewriteCase] = [
        r("fallback name and column",
          "\(p):3:9: error: invalid redeclaration of 'body'",
          "\(p):3:13: error: invalid redeclaration of 'גוף'"),
        r("module name",
          "\(p):1:8: error: no such module '_פרוב'",
          "\(p):1:11: error: no such module '״פרוב'"),
        r("keyword in quotes",
          "\(p):2:1: error: expected '{' in 'struct'",
          "\(p):2:3: error: expected '{' in 'סטרוקטור'"),
        r("several quoted keywords, a name, Type and #if",
          "\(p):3:17: warning: 'var' here; type '״שורה' and 'Type' and '#if'",
          "\(p):3:19: warning: 'בייטל' here; type '״שורה' and '״סארט' and '#אויב'"),
        r("runs inside quotes",
          "\(p):3:25: note: 'body' 'body_x' 'xbody' 'body.body' '[body: in]'",
          "\(p):3:24: note: 'גוף' 'body_x' 'xbody' 'גוף.גוף' '[גוף: אין]'"),
        r("unpaired quote",
          "\(p):3:9: error: can't use 'body'",
          "\(p):3:13: error: can't use 'body'"),
        r("inside a token whose texts differ",
          "\(p):3:30: error: '_פרוב' is not 'import'",
          "\(p):3:28: error: '״פרוב' is not 'אימפארט'"),
        r("remark after the last entry",
          "\(p):4:2: remark: 'body'",
          "\(p):4:4: remark: 'גוף'"),
        r("no entry on the line",
          "\(p):5:1: error: 'struct'",
          "\(p):5:1: error: 'סטרוקטור'"),
        r("another file",
          "/other/file.gikh:3:9: error: 'body'",
          "/other/file.gikh:3:9: error: 'body'"),
        r("fatal error is not a severity",
          "\(p):3:9: fatal error: 'body'",
          "\(p):3:9: fatal error: 'body'"),
        r("no column",
          "\(p):3: error: 'body'",
          "\(p):3: error: 'body'"),
        r("a source echo line",
          "    var body: ״שורה { \"\\(1 / 1)\" }",
          "    var body: ״שורה { \"\\(1 / 1)\" }"),
    ]

    @Test(arguments: rewriteCases)
    func rewriteLine(_ c: RewriteCase) throws {
        expectScalars(try Self.rewriter().rewrite(line: c.input), c.output, c.label)
    }

    // MARK: Also 1: ambiguous names are left alone

    @Test func anEnglishNameWithTwoYiddishNamesIsLeftAlone() throws {
        let map = SourceMap(
            gikhPath: "/q.gikh",
            entries: [
                W04.entry((2, 1, 1, 1, .fallback, "body", "גוף")),
                W04.entry((3, 1, 2, 1, .fallback, "body", "קערפער")),
            ])
        let rewriter = DiagnosticRewriter(sourceMaps: [map], keywords: try W04.table())
        expectScalars(
            rewriter.rewrite(line: "/q.gikh:5:1: error: 'body'"), "/q.gikh:5:1: error: 'body'", "ambiguous body")
    }

    // MARK: Also 2: map entries win over the keyword table

    @Test func mapEntriesWinOverTheKeywordTable() throws {
        let map = SourceMap(gikhPath: "/k.gikh", entries: [W04.entry((2, 1, 1, 1, .module, "in", "״אינ"))])
        let rewriter = DiagnosticRewriter(sourceMaps: [map], keywords: try W04.table())
        expectScalars(rewriter.rewrite(line: "/k.gikh:1:1: error: 'in'"), "/k.gikh:1:1: error: '״אינ'", "in")
    }

    // MARK: Also 3: several maps

    @Test func eachLineIsRewrittenWithItsOwnFilesMap() throws {
        let rewriter = DiagnosticRewriter(
            sourceMaps: [try W04.transpile("sourcemap").sourceMap, try W04.transpile("fallback").sourceMap],
            keywords: try W04.table())
        expectScalars(
            rewriter.rewrite(line: "/fixtures/fallback.gikh:4:9: error: 'body'"),
            "/fixtures/fallback.gikh:4:13: error: 'גוף'", "fallback.gikh line")
        expectScalars(
            rewriter.rewrite(line: "\(Self.p):3:9: error: invalid redeclaration of 'body'"),
            "\(Self.p):3:13: error: invalid redeclaration of 'גוף'", "sourcemap.gikh line")
        expectScalars(
            rewriter.rewrite(line: "\(Self.p):2:1: error: expected '{' in 'struct'"),
            "\(Self.p):2:3: error: expected '{' in 'סטרוקטור'", "sourcemap.gikh line 2")
    }

    // MARK: Also 4: rewrite(output:)

    @Test func rewriteOutputKeepsLineEnds() throws {
        let input = "a\r\n\(Self.p):3:9: error: 'body'\rb\n"
        let expected = "a\r\n\(Self.p):3:13: error: 'גוף'\rb\n"
        expectScalars(try Self.rewriter().rewrite(output: input), expected, "rewrite(output:)")
    }
}
