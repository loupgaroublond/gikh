// Task 0156, the rules at the level of `BToC.transpile`, with a fixture manifest: W09's manifest
// (Tests/Fixtures/W09/manifest.yaml) plus the lines below. Every word is a placeholder.
//
// API this suite assumes (evidence/W09/0156-tests-report.md, choices 3 and 5):
//  * the manifest's `fallbackTasks` accepts the class `key-path`; its task is the task of every
//    `key-path` fallback, and without it the task is empty;
//  * nothing else: `BToC.transpile`, `CToB.transpile`, `ModeCFile.fallbacks` as they are.

import Testing
import GikhCore

@Suite struct T0156_2_KeyPathRules {

    static let classLine = "  - {class: key-path, task: \"0999\"}\n"

    /// W09's manifest with three `var`s: גרייס (`size`, one original), and טיטל, which stands
    /// for two originals (`title` of Window, `name` of Document).
    static func manifest(classLine: String = classLine) throws -> BibliotekManifest {
        var text = try W09.text("manifest.yaml")
        let anchor = "  - {class: enum-case-pattern, task: \"0094\"}\n"
        let last = "  - {namespace: \"Kit.Window\", english: \"offset(x:)\", yiddish: \"פאררוקונג(רוחב:)\", kind: func}\n"
        try #require(text.contains(anchor) && text.contains(last))
        text = text.replacingOccurrences(of: anchor, with: anchor + classLine)
        text = text.replacingOccurrences(
            of: last,
            with: "  - {namespace: \"Kit.Document\", english: \"name\", yiddish: \"טיטל\", kind: var}\n" + last
                + "  - {namespace: \"Kit.Window\", english: \"size\", yiddish: \"גרייס\", kind: var}\n"
                + "  - {namespace: \"Kit.Window\", english: \"title\", yiddish: \"טיטל\", kind: var}\n")
        return try BibliotekManifest.load(SourceText(text: text, file: "manifest.yaml"))
    }

    static func transpile(_ modeB: String, classLine: String = classLine) throws -> ModeCFile {
        try W09.transpile(modeB, dictionaries: try W09.dictionaries(manifest: try manifest(classLine: classLine)))
    }

    @Test func aLibraryMemberIsWrittenInEnglishWithOneFallbackEntry() throws {
        let modeB = "לאז ק = א.ב(/.גרייס)\nלאז ל = /״פענצטער.גרייס\n"
        let file = try Self.transpile(modeB)
        W09.expectCodeLines(file, "let ק = א.ב(\\.size)\nlet ל = \\״פענצטער.size\n")
        #expect(
            W09.fallbackRows(file) == [
                W09.row(.fallback, 2, 18, 1, 15, "size", "גרייס"),
                W09.row(.fallback, 3, 28, 2, 19, "size", "גרייס"),
            ])
        #expect(
            file.fallbacks == [
                FallbackUse(line: 1, column: 15, fallbackClass: "key-path", task: "0999", english: "size", yiddish: "גרייס"),
                FallbackUse(line: 2, column: 19, fallbackClass: "key-path", task: "0999", english: "size", yiddish: "גרייס"),
            ])
        W09.expectMapInvariants(file, modeB)
        try W09.expectRoundTrip(file, modeB)
    }

    @Test func aWordWithSeveralOriginalsNeedsAKnownRoot() throws {
        // Unknown root: the transpiler cannot choose, the wrapper stays and nothing is reported.
        // Root written as the library type: its own member.
        let modeB = "לאז ק = א.ב(/.טיטל)\nלאז ל = /״פענצטער.טיטל\nלאז מ = /״דאקומענט.טיטל\n"
        let file = try Self.transpile(modeB)
        W09.expectCodeLines(file, "let ק = א.ב(\\.טיטל)\nlet ל = \\״פענצטער.title\nlet מ = \\״דאקומענט.name\n")
        #expect(file.fallbacks.map(\.english) == ["title", "name"])
        try W09.expectRoundTrip(file, modeB)
    }

    @Test func onlyPropertyComponentsOfKeyPathsAreWritten() throws {
        // Member accesses, calls, declarations and labels of the same word stay; so does a later
        // component the file declares, and a component after an optional chain is still written.
        let modeB = "לאז א = ב.גרייס + ג(גרייס: 1)\nסטרוקטור ״ד { בייטל ה = 0 }\nלאז ו = /״ד.ה.גרייס\nלאז ז = /״פענצטער.גרייס?.ה\n"
        let file = try Self.transpile(modeB)
        let code = W09.codeLines(file)
        expectScalars(code[0], "let א = ב.גרייס + ג(גרייס: 1)", "line 1")
        expectScalars(code[2], "let ו = \\״ד.ה.size", "line 3")
        expectScalars(code[3], "let ז = \\״פענצטער.size?.ה", "line 4")
        #expect(file.fallbacks.count == 2)
        try W09.expectRoundTrip(file, modeB)
    }

    @Test func aFileThatDeclaresTheNameKeepsIt() throws {
        let modeB = "סטרוקטור ״ד { בייטל גרייס = 0 }\nלאז ו = א.ב(/.גרייס)\nלאז ז = /״ד.גרייס\nלאז ח = /״פענצטער.גרייס\n"
        let file = try Self.transpile(modeB)
        let code = W09.codeLines(file)
        expectScalars(code[1], "let ו = א.ב(\\.גרייס)", "unknown root")
        expectScalars(code[2], "let ז = \\״ד.גרייס", "own root")
        expectScalars(code[3], "let ח = \\״פענצטער.size", "library root")
        // The same through the target facts: another file declares the name.
        var dictionaries = try W09.dictionaries(manifest: try Self.manifest())
        dictionaries.targetFacts = TargetFacts(declaredNames: ["גרייס"])
        let other = try W09.transpile("לאז ו = א.ב(/.גרייס)\n", dictionaries: dictionaries)
        W09.expectNoRewrite(other)
    }

    @Test func withoutATaskForTheClassTheFallbackHasNone() throws {
        let file = try Self.transpile("לאז ק = א.ב(/.גרייס)\n", classLine: "")
        #expect(file.fallbacks.map(\.fallbackClass) == ["key-path"])
        #expect(file.fallbacks.map(\.task) == [""])
    }

    @Test func withoutAManifestNothingChanges() throws {
        // Control: passes before the change.
        let modeB = "לאז ק = א.ב(/.גרייס)\nלאז ל = /״פענצטער.טיטל\n"
        var dictionaries = try W09.dictionaries()
        dictionaries.bibliotek = nil
        W09.expectNoRewrite(try W09.transpile(modeB, dictionaries: dictionaries))
    }
}
