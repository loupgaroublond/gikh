// Task 0189, ruling B2 (D-0144 item 6, "option 2"): in a Mode B string `\(` is a literal `/(`, the
// mirror image of Swift, where `\(` opens an interpolation and `/(` is text. Mode B opens an
// interpolation with `/(`. With the `#`s of a raw string the same holds for `\#(` and `/#(`.
// Every round trip (A→B→A, B→C→B) of a string that holds `\(`, `/(`, `\\(`, in ordinary, raw and
// multi-line literals, is byte-exact, and the compiled program prints the same.
//
// This reverses option S0 of docs/mode-b-lexer.md §5.3 (a literal `/(` is written `\u{2F}(` and
// `\(` in a Mode B string is an error).
//
// Every program is English text here; Mode B is made by `gikh to-yiddish` when a test runs.
// Measured on `9d82ac23` (evidence/W09/0189-red-run.log): the tests named `control_…` pass, every
// other test fails.

import Foundation
import GikhCore
import Testing

enum T0189Strings {
    /// Programs whose strings hold a literal `/(` (with the literal's `#`s): not writable in
    /// Mode B before the ruling.
    static let failing: [T0189.Program] = [
        T0189.Program(
            name: "slash-paren",
            source: #"""
                print("a/(b")

                """#,
            prints: "a/(b\n"),
        T0189.Program(
            name: "slash-paren-beside-an-interpolation",
            source: #"""
                let count = 3
                print("see http://host/(path)/\(count) and /(\(count)) and (/(/(")

                """#,
            prints: "see http://host/(path)/3 and /(3) and (/(/(\n"),
        // `\\` is one backslash of text; the `/(` after it is text too.
        T0189.Program(
            name: "escaped-backslash-then-slash-paren",
            source: #"""
                let count = 3
                print("\\/(a) \\(b) \\\(count) /\\(c)")

                """#,
            prints: #"\/(a) \(b) \3 /\(c)"# + "\n"),
        // In a raw string with one `#` the interpolation is `\#(`; its mirror image `/#(` is text.
        T0189.Program(
            name: "raw",
            source: ##"""
                let count = 3
                print(#"/#(a) \#(count) /( \( \\("#)

                """##,
            prints: #"/#(a) 3 /( \( \\("# + "\n"),
        T0189.Program(
            name: "raw-two-hashes",
            source: ###"""
                let count = 3
                print(##"/##(a) \##(count) /#( \#( /( \("##)

                """###,
            prints: ##"/##(a) 3 /#( \#( /( \("## + "\n"),
        T0189.Program(
            name: "multi-line",
            source: ##"""
                let count = 3
                let text = """
                    first /(a)
                    second \(count) \\(b) /
                    (c) /(\(count))
                    """
                print(text)
                print(#"""
                    raw /#(d) \#(count)
                    /( \(
                    """#)

                """##,
            prints: "first /(a)\nsecond 3 \\(b) /\n(c) /(3)\nraw /#(d) 3\n/( \\(\n"),
        // A string inside an interpolation.
        T0189.Program(
            name: "nested",
            source: #"""
                let count = 3
                print("in \(count > 2 ? "/(yes) \(count)" : "/(no)") out /(")

                """#,
            prints: "in /(yes) 3 out /(\n"),
    ]

    /// Programs with interpolations, escaped backslashes and slashes but no literal `/(` with the
    /// literal's `#`s: they round-trip before the ruling and must after it.
    static let controls: [T0189.Program] = [
        T0189.Program(
            name: "interpolation",
            source: #"""
                let count = 3
                print("x\(count)y /\(count) / (a) (/) \(count)/")

                """#,
            prints: "x3y /3 / (a) (/) 3/\n"),
        T0189.Program(
            name: "escaped-backslash",
            source: #"""
                let count = 3
                print("\\(a) \\\(count) \\\\(b) \n\"\u{28}")

                """#,
            prints: #"\(a) \3 \\(b) "# + "\n\"(\n"),
        T0189.Program(
            name: "raw-without-its-own-slash-paren",
            source: ###"""
                let count = 3
                print(#"r\(count) /( \#(count) \\("#, ##"/#( \#( \##(count)"##)

                """###,
            prints: ##"r\(count) /( 3 \\( /#( \#( 3"## + "\n"),
        T0189.Program(
            name: "multi-line-interpolation",
            source: #"""
                let count = 3
                let text = """
                    first \(count) \\(b)
                    second / (c)
                    """
                print(text)

                """#,
            prints: "first 3 \\(b)\nsecond / (c)\n"),
    ]

    /// Mode C string literals with a literal `/(`, and the Mode B text of each.
    static let literals: [(modeC: String, modeB: String)] = [
        (#""a/(b""#, #""a\(b""#),
        (#""/(""#, #""\(""#),
        (#""\(x)/(\(y))""#, #""/(x)\(/(y))""#),
        (#""\\/(a)""#, #""\\\(a)""#),
        (##"#"a/#(b) \#(x) /( \("#"##, ##"#"a\#(b) /#(x) /( \("#"##),
        (###"##"/##( \##(x) /#( \#("##"###, ###"##"\##( /##(x) /#( \#("##"###),
        ("\"\"\"\n/(a) \\(x)\n\"\"\"", "\"\"\"\n\\(a) /(x)\n\"\"\""),
        (#""\(f("/(")) /(""#, #""/(f("\(")) \(""#),
    ]
}

@Suite struct T0189_3_StringEscape {

    // MARK: Round trips

    @Test(arguments: T0189Strings.failing)
    func aStringWithALiteralSlashParenRoundTripsAndPrintsTheSame(program: T0189.Program) throws {
        try T0189.expectRoundTrips(program)
    }

    // MARK: What Mode B writes

    @Test func aToBWritesALiteralSlashParenAsBackslashParen() throws {
        let modeB = T0189.bare(try #require(try T0189.expectRoundTrips(T0189Strings.failing[0])))
        #expect(T0189.contains(modeB, #"("a\(b")"#), "Mode B: \(modeB.debugDescription)")
        #expect(!T0189.contains(modeB, "/("))
        #expect(!T0189.contains(modeB, "u{2F}"))
    }

    @Test func aToBMirrorsBothFormsInOneString() throws {
        // `"/(\(count))"` in English: text `/(`, an interpolation, text `)`.
        let program = T0189.Program(
            name: "both",
            source: #"""
                let count = 3
                print("/(\(count))")

                """#,
            prints: "/(3)\n")
        let modeB = T0189.bare(try #require(try T0189.expectRoundTrips(program)))
        let countWord = try #require(try T0189.realLexicon().entries(english: "count").first?.yiddish)
        #expect(T0189.contains(modeB, "(\"\\(/(\(countWord)))\")"), "Mode B: \(modeB.debugDescription)")
    }

    // MARK: Mode B as a person types it

    @Test func backslashParenTypedInModeBIsALiteralSlashParen() throws {
        let work = try T0189.work("typed")
        defer { try? FileManager.default.removeItem(at: work) }
        let lexicon = try T0189.realLexicon()
        let printWord = try #require(lexicon.entries(english: "print").first?.yiddish)
        let countWord = try #require(lexicon.entries(english: "count").first?.yiddish)
        let letWord = try #require(KeywordTable.compiled.yiddish(forEnglish: "let"))
        // let count = 3; print("a\(b /(count) \(") with the slashes as Mode B writes them.
        let typed = "\(letWord) \(countWord) = 3\n\(printWord)(\"a\\(b /(\(countWord)) \\(\")\n"
        try T0189.write(typed, work.appending(path: "b/main.gikh"))

        let formatted = try W08R.gikh(["fmt", "b"], in: work)
        #expect(formatted.status == 0, "fmt: \(formatted)")
        expectScalars(T0189.bare(try T0189.text(work.appending(path: "b/main.gikh"))), typed, "the file after fmt, without markers:")
        let verified = try W08R.gikh(["verify", "b"], in: work)
        #expect(verified.status == 0, "verify: \(verified)")

        let toC = try W08R.gikh(["to-hybrid", "b", "-o", "c"], in: work)
        #expect(toC.status == 0, "to-hybrid: \(toC)")
        let modeC = (try? T0189.text(work.appending(path: "c/main.swift"))) ?? ""
        #expect(T0189.contains(modeC, #"("a/(b \("#), "Mode C: \(modeC.debugDescription)")
        #expect(T0189.contains(modeC, #") /(")"#), "Mode C: \(modeC.debugDescription)")

        let toA = try W08R.gikh(["to-english", "b", "-o", "a"], in: work)
        #expect(toA.status == 0, "to-english: \(toA)")
        let english = (try? T0189.text(work.appending(path: "a/main.swift"))) ?? ""
        expectScalars(english, "let count = 3\nprint(\"a/(b \\(count) /(\")\n", "Mode A:")

        if let printed = try T0189.gikhPrints("b", in: work, "typed") {
            expectScalars(printed, "a/(b 3 /(\n", "the program prints")
        }
    }

    // MARK: The slash mapping alone

    @Test(arguments: T0189Strings.literals.indices)
    func theSlashFlipMirrorsALiteralSlashParen(index: Int) throws {
        let literal = T0189Strings.literals[index]
        let modeC = "f(" + literal.modeC + ")\n"
        let modeB = "f(" + literal.modeB + ")\n"
        expectScalars(try SlashFlip.toModeB(modeC), modeB, "toModeB")
        expectScalars(try SlashFlip.toModeC(modeB), modeC, "toModeC")
    }

    // MARK: Controls (pass on 9d82ac23)

    @Test(arguments: T0189Strings.controls)
    func control_aStringWithoutALiteralSlashParenRoundTripsAndPrintsTheSame(program: T0189.Program) throws {
        try T0189.expectRoundTrips(program)
    }

    /// An interpolation is still `/(` in Mode B.
    @Test func control_aToBWritesAnInterpolationWithASlash() throws {
        let modeB = T0189.bare(try #require(try T0189.expectRoundTrips(T0189Strings.controls[0])))
        let countWord = try #require(try T0189.realLexicon().entries(english: "count").first?.yiddish)
        #expect(T0189.contains(modeB, "\"x/(\(countWord))y //(\(countWord)) / (a) (/) /(\(countWord))/\""), "Mode B: \(modeB.debugDescription)")
    }
}
