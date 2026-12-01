// HELD (W09 P7(d), Q10): move to Tests/GikhCoreTests/W09_1_TargetFacts.swift when the API below
// exists, and add its count (7) to scripts/test-counts/. Fixtures: Tests/Fixtures/W09/held/target/.
//
// ASSUMED API (new; nothing existing changes):
//
//     /// What per-file B→C needs to know about the whole target (the per-target prepass, Q10).
//     public struct TargetFacts: Hashable, Sendable {
//         /// A property of a project type that B→C writes in English (a requirement fallback).
//         public struct RenamedProperty: Hashable, Sendable {
//             /// The type as written in Mode B; a nested type as its path joined with `.`.
//             public var type: String
//             public var yiddish: String
//             public var english: String
//             public init(type: String, yiddish: String, english: String)
//         }
//         public var properties: [RenamedProperty]
//         /// The structs among `properties`' types that have a synthesized memberwise
//         /// initializer (no `init` declared in the struct's own body), in declaration order.
//         public var memberwiseTypes: [String]
//         public init(properties: [RenamedProperty] = [], memberwiseTypes: [String] = [])
//         public static let empty: TargetFacts
//         /// The prepass over every `.gikh` file of one target, `files` as (gikh path, Mode B
//         /// text) in the order given. Throws the first file's B→C error.
//         public static func scan(_ files: [(path: String, text: String)], dictionaries: ModeCDictionaries)
//             throws(BToCError) -> TargetFacts
//         /// The file the build plugin writes and passes to every per-file command (format below).
//         public var text: String { get }
//         public static func parse(_ text: String) throws(TargetFactsError) -> TargetFacts
//     }
//     public enum TargetFactsError: Error, Hashable, Sendable { case malformed(line: Int) }
//     extension ModeCDictionaries {
//         /// Stored, default `.empty` (an `init` parameter `targetFacts:` with default `.empty`,
//         /// after the existing ones).
//         public var targetFacts: TargetFacts
//     }
//
// The facts file: UTF-8, `\n` line ends, final `\n`; the first line `gikh-target-facts 1`; then one
// line `property<TAB><type><TAB><yiddish><TAB><english>` per renamed property, then one line
// `memberwise<TAB><type>` per memberwise type, then the `declared`, `own-member` and `own-case`
// lines of task 0120 (API and rules: Tests/Fixtures/T0120/held/T0120_TargetDeclarations.swift.txt;
// facts.txt here includes them); fields escaped as in the source map (`\\`, `\t`,
// `\n`, `\r`). `parse` refuses anything else with `.malformed(line:)`: the number of the first
// bad line, where a last line without its `\n` is bad (an empty text is line 1).
//
// Rules (evidence/W09/btoc-tests-report.md §3.1 (d)):
//  * `scan`: a renamed property is a `let`/`var` binding with an identifier pattern declared
//    directly in the body of a project struct/class/enum/actor T, or of an extension of T, in any
//    file, whose name is a requirement fallback's member (a dictionary-2 `var` requirement, or a
//    fallback-table entry) of a protocol reached (with `parents:`) from the conformances T lists
//    in its declaration or in any of its extensions, in any file;
//  * per file, with the facts: the declaration of a renamed property is written in English even
//    when the conformance is in another file; inside a member of T or of an extension of T (not
//    inside a nested type), `self.X` and a bare reference `X` are written in English, unless a
//    parameter of an enclosing function, initializer, closure or accessor, or a local binding
//    in an enclosing scope, has the name X; the argument label X of a call `T(…)` (callee a plain
//    reference to a memberwise type T) is written in English, in any file;
//  * not: reads through another value (`x.X`, they compile through the wrapper), a type that does
//    not reach the protocol, a call of a type with its own initializer;
//  * one `fallback` entry per token; C→B restores everything;
//  * with `.empty` facts B→C behaves as without them.

import Testing
import GikhCore

@Suite struct W09_1_TargetFacts {

    static let files = ["models", "uses"]

    static func modeB(_ name: String) throws -> String { try W09.text("held/target/\(name).gikh") }

    static func facts() throws -> TargetFacts {
        try TargetFacts.scan(
            try files.map { (path: "/fixtures/\($0).gikh", text: try modeB($0)) },
            dictionaries: try W09.dictionaries(macros: []))
    }

    static func dictionaries() throws -> ModeCDictionaries {
        var dictionaries = try W09.dictionaries(macros: [])
        dictionaries.targetFacts = try facts()
        return dictionaries
    }

    @Test func thePrepassFindsTheRenamedPropertiesAndTheMemberwiseTypes() throws {
        let expected = try W09.text("held/target/facts.txt")
        let facts = try Self.facts()
        expectScalars(facts.text, expected, "the facts file")
        #expect(
            facts.properties.map { fp($0.type) + fp($0.yiddish) + fp($0.english) } == [
                fp("\u{05F4}רעצעפט") + fp("איידי") + fp("id"),
                fp("\u{05F4}פונקט") + fp("איידי") + fp("id"),
                fp("\u{05F4}מיט\u{05BE}אנהייב") + fp("איידי") + fp("id"),
                fp("\u{05F4}ארבעטס\u{05BE}פלאץ") + fp("איידי") + fp("id"),
            ])
        #expect(facts.memberwiseTypes.map { fp($0) } == [fp("\u{05F4}רעצעפט"), fp("\u{05F4}פונקט")])
    }

    @Test func theFactsFileReadsBack() throws {
        let facts = try Self.facts()
        #expect(try TargetFacts.parse(facts.text) == facts)
        #expect(try TargetFacts.parse("gikh-target-facts 1\n") == TargetFacts.empty)
        #expect(TargetFacts.empty.text == "gikh-target-facts 1\n")
    }

    @Test(arguments: [
        ("", 1), ("gikh-target-facts 2\n", 1), ("gikh-target-facts 1\nproperty\tא\tב\n", 2),
        ("gikh-target-facts 1\nmember\tא\n", 2), ("gikh-target-facts 1\nmemberwise\tא", 2),
        ("gikh-target-facts 1\nproperty\tא\tב\tc\td\n", 2),
    ])
    func malformedFactsAreRefused(_ text: String, _ line: Int) {
        do {
            _ = try TargetFacts.parse(text)
            Issue.record("expected malformed(line: \(line)) for \(fp(text))")
        } catch {
            #expect(error == .malformed(line: line), "\(fp(text))")
        }
    }

    @Test(arguments: ["models", "uses"])
    func eachFileGivesTheExpectedModeC(_ name: String) throws {
        let file = try W09.transpile(try Self.modeB(name), dictionaries: try Self.dictionaries())
        W09.expectCodeLines(file, try W09.text("held/target/\(name).expected"))
    }

    @Test func everyRenamedTokenHasOneFallbackEntry() throws {
        let models = try W09.transpile(try Self.modeB("models"), dictionaries: try Self.dictionaries())
        #expect(
            W09.fallbackRows(models) == [
                W09.row(.fallback, 3, 9, 2, 9, "id", "איידי"),
                W09.row(.fallback, 5, 32, 4, 30, "id", "איידי"),
                W09.row(.fallback, 8, 9, 7, 9, "id", "איידי"),
                W09.row(.fallback, 11, 9, 10, 9, "id", "איידי"),
                W09.row(.fallback, 12, 34, 11, 30, "id", "איידי"),
                W09.row(.fallback, 15, 9, 14, 9, "id", "איידי"),
                W09.row(.fallback, 17, 14, 16, 13, "id", "איידי"),
                W09.row(.fallback, 25, 24, 24, 22, "id", "איידי"),
            ])
        let uses = try W09.transpile(try Self.modeB("uses"), dictionaries: try Self.dictionaries())
        #expect(
            W09.fallbackRows(uses) == [
                W09.row(.fallback, 4, 66, 3, 51, "id", "איידי"),
                W09.row(.fallback, 5, 34, 4, 31, "id", "איידי"),
                W09.row(.fallback, 8, 29, 7, 21, "id", "איידי"),
                W09.row(.fallback, 9, 27, 8, 20, "id", "איידי"),
            ])
        #expect(W09.insertedRows(models) == [] && W09.insertedRows(uses) == [])
    }

    @Test(arguments: ["models", "uses"])
    func eachFileKeepsTheInvariantsAndRoundTrips(_ name: String) throws {
        let modeB = try Self.modeB(name)
        let file = try W09.transpile(modeB, dictionaries: try Self.dictionaries())
        W09.expectMapInvariants(file, modeB)
        try W09.expectRoundTrip(file, modeB)
    }

    @Test func withEmptyFactsOnlyTheDirectDeclarationsAreRenamed() throws {
        // Guard: the per-file rule as before the prepass. `״פונקט`'s conformance is in the other
        // file, so its property stays Yiddish; no use is renamed.
        var dictionaries = try W09.dictionaries(macros: [])
        dictionaries.targetFacts = .empty
        let models = try W09.transpile(try Self.modeB("models"), dictionaries: dictionaries)
        #expect(W09.fallbackRows(models).count == 3, "the three declarations in types that list the protocol in this file")
        let uses = try W09.transpile(try Self.modeB("uses"), dictionaries: dictionaries)
        #expect(W09.fallbackRows(uses) == [])
    }
}
