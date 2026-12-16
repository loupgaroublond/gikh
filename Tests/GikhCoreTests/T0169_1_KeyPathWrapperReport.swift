// Task 0169: a key-path component that B→C leaves in Yiddish although dictionary 2 has a `var` of
// that name may be the wrapper's computed property (docs/b-to-c.md §4.17, "Otherwise the component
// stays Yiddish"). Such a component is no longer silent: it is listed in a report of its own, next
// to the fallback report (the fallback report lists English tokens only; W09x.10 checks that).
// Fixture manifest: T0156_2's (גרייס = `size`, one original; טיטל = `title` of Window and `name` of
// Document, two originals). Every word is a placeholder.
//
// API this suite assumes:
//
//     public struct KeyPathWrapperUse: Hashable, Sendable {
//         public var line: Int, column: Int          // the Mode B position (as FallbackUse)
//         public var reason: String                  // `several-originals`, `tuple-label` or `own-name`
//         public var english: [String]               // dictionary 2's originals of the word, sorted, unique
//         public var yiddish: String                 // the component as written in Mode B
//         public init(line:column:reason:english:yiddish:)
//     }
//     extension ModeCFile { public var keyPathWrappers: [KeyPathWrapperUse] { get } }  // init: last parameter, default []
//     public enum KeyPathWrapperReport {
//         /// `file⟶line⟶column⟶reason⟶english⟶yiddish` + `\n` per use, `english` joined with `,`;
//         /// sorted and escaped as FallbackReport.render; no uses: the empty text.
//         public static func render(_ files: [(path: String, uses: [KeyPathWrapperUse])]) -> String
//     }

import Testing
import GikhCore

@Suite struct T0169_1_KeyPathWrapperReport {

    static func transpile(_ modeB: String, facts: TargetFacts = .empty) throws -> ModeCFile {
        var dictionaries = try W09.dictionaries(manifest: try T0156_2_KeyPathRules.manifest())
        dictionaries.targetFacts = facts
        return try W09.transpile(modeB, dictionaries: dictionaries)
    }

    static func use(_ line: Int, _ column: Int, _ reason: String, _ english: [String], _ yiddish: String)
        -> KeyPathWrapperUse
    {
        KeyPathWrapperUse(line: line, column: column, reason: reason, english: english, yiddish: yiddish)
    }

    @Test func aComponentWithSeveralOriginalsAndNoRootIsReported() throws {
        let file = try Self.transpile("לאז ק = א.ב(/.טיטל)\n")
        W09.expectCodeLines(file, "let ק = א.ב(\\.טיטל)\n")
        #expect(file.keyPathWrappers == [Self.use(1, 15, "several-originals", ["name", "title"], "טיטל")])
        #expect(file.fallbacks == [])
    }

    @Test func aComponentTheFileDeclaresIsReported() throws {
        let modeB = "סטרוקטור ״ד { בייטל גרייס = 0 }\nלאז ו = א.ב(/.גרייס)\n"
        let file = try Self.transpile(modeB)
        expectScalars(W09.codeLines(file)[1], "let ו = א.ב(\\.גרייס)", "stays")
        #expect(file.keyPathWrappers == [Self.use(2, 15, "own-name", ["size"], "גרייס")])
    }

    @Test func aComponentAnotherFileDeclaresIsReported() throws {
        let file = try Self.transpile("לאז ו = א.ב(/.גרייס)\n", facts: TargetFacts(declaredNames: ["גרייס"]))
        W09.expectNoRewrite(file)
        #expect(file.keyPathWrappers == [Self.use(1, 15, "own-name", ["size"], "גרייס")])
    }

    @Test func aTupleLabelOfTheTargetIsReported() throws {
        let file = try Self.transpile("לאז ו = א.ב(/.גרייס)\n", facts: TargetFacts(tupleLabels: ["גרייס"]))
        W09.expectNoRewrite(file)
        #expect(file.keyPathWrappers == [Self.use(1, 15, "tuple-label", ["size"], "גרייס")])
    }

    @Test func aComponentTheRuleWritesInEnglishIsNotReported() throws {
        // R2 (one original, nobody declares it) and R1 (a written library root).
        let file = try Self.transpile("לאז ק = א.ב(/.גרייס)\nלאז ל = /״פענצטער.טיטל\n")
        W09.expectCodeLines(file, "let ק = א.ב(\\.size)\nlet ל = \\״פענצטער.title\n")
        #expect(file.keyPathWrappers == [])
    }

    @Test func everyComponentOfAPathIsLookedAt() throws {
        // The first component is the program's own word (not in dictionary 2): not reported; the
        // second has two originals: reported, at its own column.
        let file = try Self.transpile("לאז ק = א.ב(/.ה.טיטל)\n")
        #expect(file.keyPathWrappers == [Self.use(1, 17, "several-originals", ["name", "title"], "טיטל")])
    }

    @Test func wordsThatAreNoLibraryVarAndMemberAccessesAreNotReported() throws {
        // `ה` is no dictionary-2 word; `ב.טיטל` is a member access, not a key path (it compiles
        // through the wrapper, which is inlined); a subscript and a method component are not
        // property components.
        let file = try Self.transpile("לאז ק = א.ב(/.ה)\nלאז ל = ב.טיטל\n")
        #expect(file.keyPathWrappers == [])
    }

    @Test func withoutAManifestNothingIsReported() throws {
        var dictionaries = try W09.dictionaries()
        dictionaries.bibliotek = nil
        let file = try W09.transpile("לאז ק = א.ב(/.טיטל)\n", dictionaries: dictionaries)
        #expect(file.keyPathWrappers == [])
    }

    @Test func theReportIsATabSeparatedTableSortedLikeTheFallbackReport() {
        let a = [
            Self.use(3, 2, "own-name", ["size"], "גרייס"),
            Self.use(1, 15, "several-originals", ["name", "title"], "טיט\tל"),
        ]
        let b = [Self.use(7, 1, "tuple-label", ["size"], "גרייס")]
        let text = KeyPathWrapperReport.render([(path: "b.gikh", uses: b), (path: "a.gikh", uses: a)])
        expectScalars(
            text,
            "a.gikh\t1\t15\tseveral-originals\tname,title\tטיט\\tל\n"
                + "a.gikh\t3\t2\town-name\tsize\tגרייס\n"
                + "b.gikh\t7\t1\ttuple-label\tsize\tגרייס\n",
            "report")
        #expect(KeyPathWrapperReport.render([(path: "a.gikh", uses: [])]) == "")
    }

    @Test func modeCFileKeepsItsOldInitializer() {
        let file = ModeCFile(text: "", sourceMap: SourceMap(gikhPath: "a.gikh", entries: []))
        #expect(file.keyPathWrappers == [])
    }
}
