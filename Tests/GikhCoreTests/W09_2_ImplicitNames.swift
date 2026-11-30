// W09 P8 (Q6): the implicit names `error` (in a `catch` clause without a pattern), `newValue` (in
// `set` and `willSet`) and `oldValue` (in `didSet`). Mode B writes the Yiddish of the implicit name
// (A→B translated `error` like any name); Mode C spells the binding out with that Yiddish name, so
// it compiles with no English. Rules (evidence/W09/btoc-tests-report.md §3.2):
//  * the Yiddish names come from dictionary 5's new `implicit-names:` section (no task: the
//    binding is Yiddish, not a fallback);
//  * a `catch` clause with no catch item gets ` let <error>` inserted directly after the `catch`
//    keyword (one space before each inserted token); a `set` or `willSet` accessor without a
//    parameter gets `(<newValue>)`, a `didSet` accessor `(<oldValue>)`, directly after the
//    keyword; a `get` accessor never gets anything;
//  * only when its body refers to the name: a bare reference (not after a dot, not a label, not a
//    declaration), anywhere in the body including closures and string interpolations, but not
//    inside a nested `catch` clause without a pattern (which binds its own), and not when the body
//    declares the name itself (a `let`/`var`/parameter/pattern of that name: the reference is to
//    that declaration, and an unused binding would be a warning);
//  * every inserted token has a source-map entry with an empty `gikhText`, at the Mode B position
//    right after the keyword: `let` kind `keyword`, the name kind `name`, `(` and `)` kind `text`;
//    no `fallback` entry;
//  * C→B removes exactly what was inserted, so B→C→B is byte-exact; a binding written out in Mode
//    B has ordinary entries and stays.

import Testing
import GikhCore

@Suite struct W09_2_ImplicitNames {

    static func transpile(_ modeB: String) throws -> ModeCFile {
        try W09.transpile(modeB, dictionaries: try W09.dictionaries())
    }

    static func expectUnchangedRoundTrip(
        _ modeB: String, _ modeC: String, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let file = try transpile(modeB)
        W09.expectCodeLines(file, modeC, sourceLocation: sourceLocation)
        #expect(W09.insertedRows(file) == [], "inserted tokens", sourceLocation: sourceLocation)
        try W09.expectRoundTrip(file, modeB, sourceLocation: sourceLocation)
    }

    // MARK: The fixture

    @Test func dictionaryFiveHasTheThreeImplicitNames() throws {
        let entries = try W09.dictionary5().filter { $0.entry.namespace.path == "#implicit-name" }
        #expect(
            entries.map { fp($0.entry.english.text) + fp($0.entry.yiddish.text) } == [
                fp("error") + fp("טעות"),
                fp("newValue") + fp("נייע\u{05BE}ווערט"),
                fp("oldValue") + fp("אלטע\u{05BE}ווערט"),
            ])
    }

    @Test func theFixtureGivesTheExpectedModeC() throws {
        let file = try Self.transpile(try W09.text("implicit.gikh"))
        W09.expectCodeLines(file, try W09.text("implicit.expected"))
    }

    @Test func everyInsertedTokenHasAnEntryWithAnEmptyGikhText() throws {
        let file = try Self.transpile(try W09.text("implicit.gikh"))
        #expect(
            W09.insertedRows(file) == [
                W09.row(.text, 6, 12, 5, 13, "(", ""),
                W09.row(.name, 6, 13, 5, 13, "נייע\u{05BE}ווערט", ""),
                W09.row(.text, 6, 33, 5, 13, ")", ""),
                W09.row(.text, 9, 16, 8, 18, "(", ""),
                W09.row(.name, 9, 17, 8, 18, "נייע\u{05BE}ווערט", ""),
                W09.row(.text, 9, 37, 8, 18, ")", ""),
                W09.row(.text, 10, 15, 9, 18, "(", ""),
                W09.row(.name, 10, 16, 9, 18, "אלטע\u{05BE}ווערט", ""),
                W09.row(.text, 10, 36, 9, 18, ")", ""),
                W09.row(.keyword, 17, 13, 16, 11, "let", ""),
                W09.row(.name, 17, 17, 16, 11, "טעות", ""),
            ])
        #expect(W09.fallbackRows(file) == [], "an explicit binding is not a fallback")
    }

    @Test func theFixturesMapKeepsTheInvariants() throws {
        let modeB = try W09.text("implicit.gikh")
        W09.expectMapInvariants(try Self.transpile(modeB), modeB)
    }

    @Test func cToBGivesBackTheFixtureByteForByte() throws {
        try W09.expectRoundTrip(try W09.text("implicit.gikh"), dictionaries: try W09.dictionaries())
    }

    @Test func theMapWithInsertedTokensKeepsTheSourceMapFormat() throws {
        // The format is unchanged: an inserted token is an ordinary line with an empty last field.
        let file = try Self.transpile(try W09.text("implicit.gikh"))
        let text = file.sourceMap.serialized()
        #expect(try SourceMap.parse(text) == file.sourceMap)
    }

    @Test func aCompilerPositionOnAnInsertedTokenMapsToJustAfterTheKeyword() throws {
        // Mode C line 17 is `    } catch let טעות {` (`let` at byte column 13, the name at 17); the
        // compiler reports .gikh line 16 through `#sourceLocation`.
        let file = try Self.transpile(try W09.text("implicit.gikh"))
        #expect(file.sourceMap.gikhPosition(line: 16, swiftColumn: 13) == LineColumn(line: 16, column: 11))
        #expect(file.sourceMap.gikhPosition(line: 16, swiftColumn: 19) == LineColumn(line: 16, column: 11))
        // Mode C line 6 `        set(נייע־ווערט) { … }`: the name starts at byte column 13.
        #expect(file.sourceMap.gikhPosition(line: 5, swiftColumn: 13) == LineColumn(line: 5, column: 13))
    }

    // MARK: Spacing survives the round trip

    @Test func aCatchWithoutASpaceBeforeTheBraceRoundTrips() throws {
        let modeB = """
            פונקציע פ() {
                טאן {} פאנג{ _ = טעות }
                טאן {} פאנג  { _ = טעות }
                טאן {} פאנג
                {
                    _ = טעות
                }
            }

            """
        let file = try Self.transpile(modeB)
        W09.expectCodeLines(
            file,
            """
            func פ() {
                do {} catch let טעות{ _ = טעות }
                do {} catch let טעות  { _ = טעות }
                do {} catch let טעות
                {
                    _ = טעות
                }
            }

            """)
        try W09.expectRoundTrip(file, modeB)
    }

    @Test func accessorsWithoutASpaceRoundTrip() throws {
        let modeB = """
            סטרוקטור ״ז {
                בייטל ב = 0
                בייטל ג: Int { קריג{ ב } שטעל{ ב = נייע־ווערט } }
            }

            """
        let file = try Self.transpile(modeB)
        W09.expectCodeLines(
            file,
            """
            struct ״ז {
                var ב = 0
                var ג: Int { get{ ב } set(נייע־ווערט){ ב = נייע־ווערט } }
            }

            """)
        try W09.expectRoundTrip(file, modeB)
    }

    // MARK: Where nothing is inserted

    @Test func aBodyThatDoesNotReferToTheNameGetsNothing() throws {
        try Self.expectUnchangedRoundTrip(
            """
            סטרוקטור ״ז {
                בייטל ב = 0
                בייטל ג: Int {
                    קריג { ב }
                    שטעל { ב = 1 }
                }
                בייטל ד = 0 {
                    וועט־שטעל { ב = 2 }
                    נאכן־שטעל { ב = ד }
                }
            }
            פונקציע פ() {
                טאן {} פאנג { _ = 1 }
            }

            """,
            """
            struct ״ז {
                var ב = 0
                var ג: Int {
                    get { ב }
                    set { ב = 1 }
                }
                var ד = 0 {
                    willSet { ב = 2 }
                    didSet { ב = ד }
                }
            }
            func פ() {
                do {} catch { _ = 1 }
            }

            """)
    }

    @Test func aBindingWrittenInModeBStaysAsWritten() throws {
        // The ambiguity Q6 must survive: Mode B that spells the binding out round-trips unchanged.
        try Self.expectUnchangedRoundTrip(
            """
            סטרוקטור ״ז {
                בייטל ב = 0
                בייטל ג: Int {
                    קריג { ב }
                    שטעל(נייע־ווערט) { ב = נייע־ווערט }
                }
                בייטל ד = 0 {
                    נאכן־שטעל(אלטע־ווערט) { ב = אלטע־ווערט }
                }
            }
            פונקציע פ() {
                טאן {} פאנג לאז טעות { _ = טעות }
            }

            """,
            """
            struct ״ז {
                var ב = 0
                var ג: Int {
                    get { ב }
                    set(נייע־ווערט) { ב = נייע־ווערט }
                }
                var ד = 0 {
                    didSet(אלטע־ווערט) { ב = אלטע־ווערט }
                }
            }
            func פ() {
                do {} catch let טעות { _ = טעות }
            }

            """)
    }

    @Test func otherBindingsAndPatternsAreLeftAlone() throws {
        // A catch with a pattern binds its own name; a setter with another parameter name, too.
        try Self.expectUnchangedRoundTrip(
            """
            סטרוקטור ״ז {
                בייטל ב = 0
                בייטל ג: Int {
                    קריג { ב }
                    שטעל(נייע) { ב = נייע + נייע־ווערט }
                }
            }
            פונקציע פ() {
                טאן {} פאנג לאז ע { _ = ע; _ = טעות }
            }

            """,
            """
            struct ״ז {
                var ב = 0
                var ג: Int {
                    get { ב }
                    set(נייע) { ב = נייע + נייע־ווערט }
                }
            }
            func פ() {
                do {} catch let ע { _ = ע; _ = טעות }
            }

            """)
    }

    @Test func aGetterNeverGetsAParameter() throws {
        try Self.expectUnchangedRoundTrip(
            """
            סטרוקטור ״ז {
                בייטל נייע־ווערט = 0
                בייטל ג: Int {
                    קריג { נייע־ווערט }
                }
            }

            """,
            """
            struct ״ז {
                var נייע־ווערט = 0
                var ג: Int {
                    get { נייע־ווערט }
                }
            }

            """)
    }

    @Test func aBodyThatDeclaresTheNameOrUsesItOnlyAfterADotGetsNothing() throws {
        try Self.expectUnchangedRoundTrip(
            """
            פונקציע פ(_ ק: ״ז) {
                טאן {} פאנג { לאז טעות = 1; _ = טעות }
                טאן {} פאנג { _ = ק.טעות }
                טאן {} פאנג { _ = { (טעות: Int) אין טעות } }
            }

            """,
            """
            func פ(_ ק: ״ז) {
                do {} catch { let טעות = 1; _ = טעות }
                do {} catch { _ = ק.טעות }
                do {} catch { _ = { (טעות: Int) in טעות } }
            }

            """)
    }

    @Test func aReferenceInsideAClosureCounts() throws {
        let modeB = """
            פונקציע פ() {
                טאן {} פאנג { לאז ק = { טעות }; _ = ק }
            }

            """
        let file = try Self.transpile(modeB)
        W09.expectCodeLines(
            file,
            """
            func פ() {
                do {} catch let טעות { let ק = { טעות }; _ = ק }
            }

            """)
        try W09.expectRoundTrip(file, modeB)
    }

    @Test func aNestedCatchBindsItsOwnName() throws {
        // The outer clause refers to `טעות` only inside the inner clause, which binds its own.
        let modeB = """
            פונקציע פ() {
                טאן {} פאנג {
                    טאן {} פאנג { _ = טעות }
                }
            }

            """
        let file = try Self.transpile(modeB)
        W09.expectCodeLines(
            file,
            """
            func פ() {
                do {} catch {
                    do {} catch let טעות { _ = טעות }
                }
            }

            """)
        try W09.expectRoundTrip(file, modeB)
    }

    @Test func withoutImplicitNamesInDictionaryFiveNothingIsInserted() throws {
        // Guard: today's behaviour when dictionary 5 has no `implicit-names:` section.
        let file = try W09.transpile(
            try W09.text("implicit.gikh"), dictionaries: try W09.dictionariesWithoutNewSections())
        #expect(W09.insertedRows(file) == [])
        let code = W09.codeLines(file)
        #expect(code.count == 19)
        if code.count == 19 {
            expectScalars(code[4], "        set { ב = נייע\u{05BE}ווערט }", "the setter")
            expectScalars(code[15], "    } catch {", "the catch clause")
        }
    }
}
