// W04.7: which quoted English words a diagnostic rewrites (D-0039 item 2, task 0073).
//
// Rule: inside quotes, a run that is a keyword row's English is replaced by that keyword's Yiddish
// (after the fallback/module rule), UNLESS the file's source map has a `name` entry with that Mode C
// text and no `keyword` entry with it. The maps are made by the real `BToC.transpile` on small Mode B
// sources, with the fixture dictionaries plus two extra keyword rows (`copy`, `none`). Latin names such
// as `.copy()` are typed as written in Mode B (the review's reproducers). Lines are compared by scalars.

import Testing
import GikhCore

@Suite struct W04_7_RewriterKeywordUses {

    // Plain Hebrew, no points: extra keyword rows for the contextual keywords the fixture lacks.
    static let copyY = "קאפירן"
    static let noneY = "גארניט"

    static func table() throws -> KeywordTable {
        let base = try W04.table()
        return try KeywordTable(rows: base.rows + [
            KeywordRow(english: "copy", yiddish: copyY, tier: .canonical),
            KeywordRow(english: "none", yiddish: noneY, tier: .canonical),
        ])
    }

    /// The Yiddish of keyword row `english` in the table.
    static func y(_ english: String) throws -> String {
        guard let row = try table().rows.first(where: { $0.english == english }) else {
            throw W04Failure("no keyword row for \(english)")
        }
        return row.yiddish
    }

    /// The source map of `lines` (Mode B, one marked line each) as the real B→C writes it.
    static func map(_ path: String, _ lines: [String]) throws -> SourceMap {
        let text = lines.map { "\u{200F}\u{2067}" + $0 + "\u{2069}\n" }.joined()
        let dictionaries = ModeCDictionaries(keywords: try table(), fallbacks: try W04.fallbackTable())
        return try BToC.transpile(text, gikhPath: path, dictionaries: dictionaries).sourceMap
    }

    static func rewriter(_ maps: [SourceMap]) throws -> DiagnosticRewriter {
        DiagnosticRewriter(sourceMaps: maps, keywords: try table())
    }

    static func has(_ map: SourceMap, _ kind: SourceMapEntryKind, _ text: String) -> Bool {
        map.entries.contains { $0.kind == kind && W04.same($0.swiftText, text) }
    }

    // Files. N: `copy` and `none` only as names (the review's `[1].copy()` and `case none`).
    // K: `copy` only as a keyword. B: `copy` as a name and as a keyword.
    static func nameFile() throws -> SourceMap {
        try map("/n.gikh", ["לאז א = [1].copy()", "רשימה ״ע { פאל none }"])
    }
    static func keywordFile() throws -> SourceMap {
        try map("/k.gikh", ["לאז א = 1", "לאז ב = \(copyY) א"])
    }
    static func bothFile() throws -> SourceMap {
        try map("/b.gikh", ["לאז א = [1].copy()", "לאז ב = \(copyY) א"])
    }
    static func neitherFile() throws -> SourceMap {
        try map("/x.gikh", ["לאז א = 1"])
    }

    // The maps really hold what the tests below assume (a failing test here means a wrong fixture).
    @Test func theFilesHaveTheEntriesTheTestsAssume() throws {
        let n = try Self.nameFile()
        #expect(Self.has(n, .name, "copy") && !Self.has(n, .keyword, "copy"), "N: copy name only")
        #expect(Self.has(n, .name, "none") && !Self.has(n, .keyword, "none"), "N: none name only")
        let k = try Self.keywordFile()
        #expect(Self.has(k, .keyword, "copy") && !Self.has(k, .name, "copy"), "K: copy keyword only")
        let b = try Self.bothFile()
        #expect(Self.has(b, .keyword, "copy") && Self.has(b, .name, "copy"), "B: copy both")
        let x = try Self.neitherFile()
        #expect(!Self.has(x, .keyword, "copy") && !Self.has(x, .name, "copy"), "X: copy neither")
    }

    // MARK: Name entry only: left

    @Test func aNameOnlyCopyIsLeft() throws {
        let r = try Self.rewriter([try Self.nameFile()])
        expectScalars(
            r.rewrite(line: "/n.gikh:9:1: error: value of type '[Int]' has no member 'copy'"),
            "/n.gikh:9:1: error: value of type '[Int]' has no member 'copy'", "copy name only")
    }

    @Test func aNameOnlyNoneInsideALongerQuotedRunIsLeft() throws {
        let r = try Self.rewriter([try Self.nameFile()])
        expectScalars(
            r.rewrite(line: "/n.gikh:9:1: error: cannot convert 'Optional<״ע>.none' to 'Int'"),
            "/n.gikh:9:1: error: cannot convert 'Optional<״ע>.none' to 'Int'", "Optional.none")
        expectScalars(
            r.rewrite(line: "/n.gikh:9:1: error: 'none' and 'copy'"),
            "/n.gikh:9:1: error: 'none' and 'copy'", "both names")
    }

    @Test func aNameOnlyWordIsLeftButAnotherKeywordInTheSameMessageIsReplaced() throws {
        let r = try Self.rewriter([try Self.nameFile()])
        let letY = try Self.y("let")
        expectScalars(
            r.rewrite(line: "/n.gikh:9:1: error: 'copy' is not 'let'"),
            "/n.gikh:9:1: error: 'copy' is not '\(letY)'", "copy left, let replaced")
    }

    // MARK: Keyword entry only, both, neither: replaced

    @Test func aKeywordOnlyCopyIsReplaced() throws {
        let r = try Self.rewriter([try Self.keywordFile()])
        expectScalars(
            r.rewrite(line: "/k.gikh:9:1: error: no member 'copy'"),
            "/k.gikh:9:1: error: no member '\(Self.copyY)'", "keyword only")
        expectScalars(
            r.rewrite(line: "/k.gikh:9:1: error: cannot use 'Optional<״ע>.copy'"),
            "/k.gikh:9:1: error: cannot use 'Optional<״ע>.\(Self.copyY)'", "keyword only, in a run")
    }

    @Test func aWordUsedAsNameAndAsKeywordIsReplaced() throws {
        let r = try Self.rewriter([try Self.bothFile()])
        expectScalars(
            r.rewrite(line: "/b.gikh:9:1: error: no member 'copy'"),
            "/b.gikh:9:1: error: no member '\(Self.copyY)'", "both")
    }

    @Test func aKeywordTheFileDoesNotContainIsReplaced() throws {
        let r = try Self.rewriter([try Self.neitherFile()])
        let typeY = try Self.y("Type")
        let ifY = try Self.y("#if")
        expectScalars(
            r.rewrite(line: "/x.gikh:9:1: error: 'copy' 'Type' '#if'"),
            "/x.gikh:9:1: error: '\(Self.copyY)' '\(typeY)' '\(ifY)'", "neither")
    }

    @Test func aContextualKeywordTheFileUsesAsAKeywordAndQuotedIsReplaced() throws {
        let map = try Self.map("/g.gikh", ["בייטל ט: ״צאל { קריג { 1 } }"])
        #expect(Self.has(map, .keyword, "get"), "g.gikh uses get as a keyword")
        let r = try Self.rewriter([map])
        let getY = try Self.y("get")
        expectScalars(
            r.rewrite(line: "/g.gikh:9:1: error: expected '{' after 'get'"),
            "/g.gikh:9:1: error: expected '{' after '\(getY)'", "get")
    }

    @Test func aPoundKeywordTheFileUsesIsReplaced() throws {
        let map = try Self.map("/p.gikh", ["\(try Self.y("#if")) אמת", "\(try Self.y("#endif"))"])
        #expect(Self.has(map, .keyword, "#if"), "p.gikh uses #if")
        let r = try Self.rewriter([map])
        expectScalars(
            r.rewrite(line: "/p.gikh:9:1: error: expected '#endif' for '#if'"),
            "/p.gikh:9:1: error: expected '\(try Self.y("#endif"))' for '\(try Self.y("#if"))'", "#if")
    }

    // MARK: Two files in one rewriter

    @Test func aNameInOneFileDoesNotAffectTheOtherFile() throws {
        let r = try Self.rewriter([try Self.nameFile(), try Self.neitherFile()])
        expectScalars(
            r.rewrite(line: "/n.gikh:9:1: error: no member 'copy'"),
            "/n.gikh:9:1: error: no member 'copy'", "file A leaves copy")
        expectScalars(
            r.rewrite(line: "/x.gikh:9:1: error: no member 'copy'"),
            "/x.gikh:9:1: error: no member '\(Self.copyY)'", "file B replaces copy")
    }

    // MARK: Unchanged rules

    @Test func fallbackAndModuleReplacementsAreUnchanged() throws {
        let map = try W04.transpile("sourcemap").sourceMap
        let r = DiagnosticRewriter(sourceMaps: [map], keywords: try Self.table())
        let p = "/fixtures/sourcemap.gikh"
        expectScalars(
            r.rewrite(line: "\(p):9:1: error: 'body' in '_פרוב' and 'copy'"),
            "\(p):9:1: error: 'גוף' in '״פרוב' and '\(Self.copyY)'", "fallback, module, neither-copy")
    }

    @Test func aFallbackNameWinsOverANameEntryAndTheKeywordTable() throws {
        // An English name the map shows as a fallback is replaced from the map, as before.
        let map = SourceMap(
            gikhPath: "/f.gikh",
            entries: [
                W04.entry((2, 1, 1, 1, .fallback, "copy", "קאפיע")),
                W04.entry((2, 10, 1, 10, .name, "copy", "copy")),
            ])
        let r = try Self.rewriter([map])
        expectScalars(r.rewrite(line: "/f.gikh:9:1: error: 'copy'"), "/f.gikh:9:1: error: 'קאפיע'", "fallback")
    }
}
