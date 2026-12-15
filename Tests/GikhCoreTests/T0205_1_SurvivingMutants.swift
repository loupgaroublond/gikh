// Task 0205 (review of 0193/0194/0197, F2): what the fixes of tasks 0193 and 0194 do and no test
// held. Each test here passes on `a387fab4` and fails under one of the review's surviving
// mutations (evidence/W09/0205-mutation-run.md has the table):
//
//  * M10, M11, M20: an own extension member of a library type in ANOTHER file makes the key-path
//    rule R1 stand back (D-0157 item 8; docs/b-to-c.md §4.17, limit 1 closed), in one command and
//    through the facts file;
//  * M14: an own tuple label `offset`/`element` in another file keeps the §4.16 rule back
//    (D-0157 item 4), each name for itself;
//  * M18, M21: the `tuple-label` and `extension-property` lines of the facts file, their order
//    and their sorting (§4.9a);
//  * M23: R1 does not stand back for a tuple label;
//  * M17: `_` is no tuple label (the half of M17 that a compiling program can show).
//
// Programs are English text, converted at test time; helpers in T0193Support and T0204Support.

import Foundation
import GikhCore
import Testing

enum T0205Programs {
    /// The review's probe (c): own members of library types in one file, the key paths in
    /// another. `y` and `count` are members the library has too; `isEmpty` is in a clause that is
    /// not compiled on macOS.
    static let crossFile = T0193Program(
        name: "extension-members-in-another-file",
        files: [
            "Ext": #"""
            import Foundation
            extension CGPoint { var y: String { "own y" } }
            extension String {
                #if os(macOS)
                var count: String { "own count" }
                #else
                var isEmpty: String { "x" }
                #endif
            }

            """#,
            "main": #"""
            import Foundation
            print(CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y], "abc"[keyPath: \String.count], zzProbe(\String.isEmpty), ["a"].map(\.isEmpty))
            print(zzProbe(\CGPoint.x), CGPoint(x: 1, y: 2)[keyPath: \CGPoint.x])

            """#,
        ], prints: "own y own count computed [false]\nstored at 0 1.0\n", kept: ["y", "count", "isEmpty"])

    /// The member under two levels of `#if`, in a third file, with the literal's file first in
    /// the alphabet.
    static let crossFileNested = T0193Program(
        name: "extension-member-under-if-in-a-third-file",
        files: [
            "A": #"""
            import Foundation
            func read() -> String { CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y] }

            """#,
            "Other": "struct Other { var z = 1 }\n",
            "Z": #"""
            import Foundation
            extension CGPoint {
                #if true
                #if canImport(Foundation)
                var y: String { "own y" }
                #endif
                #endif
            }

            """#,
            "main": "print(read(), Other().z)\n",
        ], prints: "own y 1\n", kept: ["y"])

    /// D-0157 item 4: the labels of `enumerated()` declared as own tuple labels in another file.
    static let ownOffset = T0193Program(
        name: "own-offset-and-element-in-another-file",
        files: [
            "Types": "typealias Step = (offset: Int, element: String)\n",
            "main": #"""
            let steps: [Step] = [(1, "a"), (2, "b")]
            print(steps.map(\.offset), steps[0].element, steps.map { $0.element }, steps.map(\Step.element))

            """#,
        ], prints: "[1, 2] a [\"a\", \"b\"] [\"a\", \"b\"]\n", kept: ["offset", "element"])

    /// Each name for itself: only `offset` is an own label; `element` is still the library's.
    static let ownOffsetOnly = T0193Program(
        name: "own-offset-only",
        files: [
            "Types": "typealias Step = (offset: Int, name: String)\n",
            "main": #"""
            let steps: [Step] = [(1, "a"), (2, "b")]
            print(steps.map(\.offset), steps[1].offset, ["x", "y"].enumerated().map { $0.element }, ["z"].enumerated().map(\.element))

            """#,
        ], prints: "[1, 2] 2 [\"x\", \"y\"] [\"z\"]\n", kept: ["offset"])

    /// Both new kinds of fact, several of each, spread over three files and repeated.
    static let bothKinds = T0193Program(
        name: "tuple-labels-and-extension-properties",
        files: [
            "Ext": #"""
            import Foundation
            extension CGPoint {
                var y: String { "own y" }
                var last: Int { 2 }
                #if true
                var first: Int { 1 }
                #endif
            }
            extension String { var count: String { "own count" } }
            typealias Stat = (count: Int, name: String, total: Int)

            """#,
            "More": #"""
            extension Int { var isEmpty: Bool { false }; var last: Int { 9 } }
            let seed = (title: "t", first: 8, count: 3)
            func pairs() -> [(left: Int, right: Int)] { [(1, 2)] }

            """#,
            "main": #"""
            import Foundation
            let all: [Stat] = [(1, "a", 3)]
            print(CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y], "abc"[keyPath: \String.count], all.map(\.count), all.map(\.total))
            print([seed].map(\.first), pairs().map(\.right), 5[keyPath: \Int.isEmpty], CGPoint(x: 1, y: 2).last + CGPoint(x: 1, y: 2).first)

            """#,
        ], prints: "own y own count [1] [3]\n[8] [2] false 3\n", kept: ["y", "count", "first"])

    /// M23: a tuple label with the name of a library member, and a key path with a written root
    /// that does name the library's member. In one file, and with the label in another.
    static let tupleLabelAndRoot: [T0193Program] = [
        T0193Program(
            name: "tuple-label-and-written-root-one-file",
            files: [
                "main": #"""
                import Foundation
                typealias Pair = (x: Int, y: Int)
                let pair: Pair = (1, 2)
                print(zzProbe(\CGPoint.y), CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y], pair.y, [pair].map(\.y))

                """#
            ], prints: "stored at 8 2.0 2 [2]\n"),
        T0193Program(
            name: "tuple-label-and-written-root-two-files",
            files: [
                "Types": "typealias Pair = (x: Int, y: Int)\nlet pair: Pair = (1, 2)\n",
                "main": #"""
                import Foundation
                print(zzProbe(\CGPoint.y), CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y], pair.y, [pair].map(\.y))

                """#,
            ], prints: "stored at 8 2.0 2 [2]\n"),
    ]

    /// M17: an element without a label, and the parameters of function types.
    static let noLabel = T0193Program(
        name: "underscore-and-function-type-parameters",
        files: [
            "Types": #"""
            typealias Loose = (_: Int, size: Int)
            func apply(_ body: (_ value: Int) -> Int) -> Int { body(1) }
            func each(_ body: (_ item: (_: Int, name: String), _ index: Int) -> Int) -> Int { body((1, "a"), 2) }

            """#,
            "main": #"""
            let loose: Loose = (1, 2)
            print(loose.size, loose.0, apply { $0 + 1 }, each { $0.0 + $0.name.count + $1 })

            """#,
        ], prints: "2 1 2 4\n")
}

@Suite(.serialized) struct T0205_1_SurvivingMutants {

    // MARK: M10, M11, M20: own extension members of another file (D-0157 item 8)

    /// One command: the English program and Mode C print the same.
    @Test(arguments: [T0205Programs.crossFile, T0205Programs.crossFileNested])
    func anExtensionMemberOfAnotherFileIsTheOwnMember(_ program: T0193Program) throws {
        try T0193.expectSameMeaning(program)
    }

    /// The component keeps the name the extension declares and is not reported; the library's
    /// member beside it (`\CGPoint.x`) is still written in English with its rows.
    @Test func theComponentStaysYiddishAndTheOtherMemberDoesNot() throws {
        try T0193_1_ExtensionMembersUnderIf.expectKept(T0205Programs.crossFile)
        try T0193_1_ExtensionMembersUnderIf.expectKept(T0205Programs.crossFileNested)
        let converted = try #require(try T0193.converted(T0205Programs.crossFile))
        let main = converted.code["main"] ?? []
        #expect(T0145.has(main, ".x), ") && T0145.has(main, ".x])"), "\(main)")
        #expect(converted.keyPathRows("x").count == 2, "\(converted.rows)")
    }

    /// Through the facts file (the build plugin's two steps): the file has one
    /// `extension-property` line per member, with the name the extension declares, and Mode C
    /// made with it means the same and is the Mode C of the one command.
    @Test func theFactsFileCarriesTheExtensionMembers() throws {
        let program = T0205Programs.crossFile
        let facts = try #require(try T0204.facts(program))
        defer { facts.remove() }
        let properties = T0204.values("extension-property", in: facts.text)
        #expect(properties.count == 3 && T0204.ascending(properties), "\(properties)")
        let oneCommand = try #require(try T0193.converted(program))
        let declared = try #require(T0193.between("{ var ", ":", in: oneCommand.code["Ext"] ?? []))
        #expect(properties.contains { W08R.sameScalars($0, declared) }, "\(declared) is not in \(properties)")
        try T0193.expectSameMeaning(program, facts.option)
        try T0193_1_ExtensionMembersUnderIf.expectKept(program, facts.option)
        let twoSteps = try #require(try T0193.converted(program, facts.option))
        #expect(twoSteps.code == oneCommand.code)
        #expect(twoSteps.rows.map(\.english) == oneCommand.rows.map(\.english))
    }

    /// The same for the member under `#if` in a third file.
    @Test func theFactsFileCarriesAMemberUnderIf() throws {
        let program = T0205Programs.crossFileNested
        let facts = try #require(try T0204.facts(program))
        defer { facts.remove() }
        #expect(T0204.values("extension-property", in: facts.text).count == 1, "\(facts.text)")
        try T0193.expectSameMeaning(program, facts.option)
        try T0193_1_ExtensionMembersUnderIf.expectKept(program, facts.option)
    }

    /// The documented opt-out (§4.17, "Under `--no-target-facts`"; limit 1 stays open there): the
    /// file alone does not know the other file's extension, the English name is written and
    /// reported.
    @Test func control_withoutTargetFactsTheOtherFileIsNotSeen() throws {
        let converted = try #require(try T0193.converted(T0205Programs.crossFile, [T0145.optOut]))
        #expect(T0145.has(converted.code["main"] ?? [], ".y], "))
        #expect(converted.keyPathRows("y").count == 1, "\(converted.rows)")
    }

    // MARK: M14: own `offset`/`element` labels of another file (D-0157 item 4)

    /// The own labels stay Yiddish in the other file, in a key path and in a member access, are
    /// not reported, and the program means the same; in one command and in two steps.
    @Test func ownLabelsOfAnotherFileKeepTheTupleLabelRuleBack() throws {
        let program = T0205Programs.ownOffset
        try T0193.expectSameMeaning(program)
        try Self.expectNoTupleLabelFallback(program, ["offset", "element"])
        let facts = try #require(try T0204.facts(program))
        defer { facts.remove() }
        #expect(T0204.values("tuple-label", in: facts.text).count == 2, "\(facts.text)")
        try T0193.expectSameMeaning(program, facts.option)
        try Self.expectNoTupleLabelFallback(program, ["offset", "element"], facts.option)
    }

    /// Each name for itself: with only `offset` declared, `element` of `enumerated()` is still
    /// written in English and reported (class `tuple-label`), and the program means the same.
    @Test func onlyTheDeclaredLabelStandsBack() throws {
        let program = T0205Programs.ownOffsetOnly
        try T0193.expectSameMeaning(program)
        try Self.expectNoTupleLabelFallback(program, ["offset"])
        let converted = try #require(try T0193.converted(program))
        let main = converted.code["main"] ?? []
        #expect(T0145.has(main, "$0.element }") && T0145.has(main, "(\\.element)"), "\(main)")
        let rows = converted.rows.filter { $0.english == "element" }
        #expect(rows.count == 2 && rows.allSatisfy { $0.fallbackClass == "tuple-label" && $0.file == "main" }, "\(converted.rows)")
    }

    /// The documented opt-out: without the facts the other file's labels are not known, `offset`
    /// is written in English and reported.
    @Test func control_withoutTargetFactsTheLabelIsWrittenInEnglish() throws {
        let converted = try #require(try T0193.converted(T0205Programs.ownOffset, [T0145.optOut]))
        #expect(T0145.has(converted.code["main"] ?? [], "(\\.offset)"))
        #expect(converted.rows.contains { $0.english == "offset" && $0.fallbackClass == "tuple-label" }, "\(converted.rows)")
    }

    // MARK: M18, M21: the facts file with both kinds

    /// The line kinds of the facts file in the order `TargetFacts.parse` accepts.
    static let kinds = [
        "property", "memberwise", "declared", "own-member", "own-case", "own-subscript", "extension-init", "tuple-label",
        "extension-property",
    ]

    /// `gikh target-facts` on a target with both kinds: the `tuple-label` lines, then the
    /// `extension-property` lines, after every other kind; each list unique and sorted by Unicode
    /// scalar values; the same bytes whatever the order of the files; `TargetFacts.parse` reads
    /// the file back and writes the same text; and Mode C made with it means the same.
    @Test func theFactsFileHasBothKindsInOrderAndSorted() throws {
        let program = T0205Programs.bothKinds
        let facts = try #require(try T0204.facts(program))
        defer { facts.remove() }
        let lines = facts.text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        #expect(lines.first == TargetFacts.header && lines.last == "", "\(lines.prefix(1)) … \(lines.suffix(1))")
        let order = lines.dropFirst().dropLast().map { line in Self.kinds.firstIndex(of: String(line.prefix { $0 != "\t" })) ?? -1 }
        #expect(!order.contains(-1) && order == order.sorted(), "\(order)")
        let labels = T0204.values("tuple-label", in: facts.text)
        let properties = T0204.values("extension-property", in: facts.text)
        // count, name, total, title, first, left, right; y, last, first, count, isEmpty.
        #expect(labels.count == 7 && T0204.ascending(labels), "\(labels)")
        #expect(properties.count == 5 && T0204.ascending(properties), "\(properties)")
        #expect(order.suffix(12) == Array(repeating: 7, count: 7) + Array(repeating: 8, count: 5), "\(order)")

        let parsed = try TargetFacts.parse(facts.text)
        #expect(parsed.tupleLabels == labels && parsed.extensionProperties == properties)
        #expect(Array(parsed.text.utf8) == Array(facts.text.utf8))

        let reversed = try #require(try T0204.facts(program, reversed: true))
        defer { reversed.remove() }
        #expect(Array(reversed.text.utf8) == Array(facts.text.utf8), "the facts depend on the order of the files")

        try T0193.expectSameMeaning(program)
        try T0193.expectSameMeaning(program, facts.option)
        try T0193_1_ExtensionMembersUnderIf.expectKept(program, facts.option)
    }

    /// The text of facts built by hand (placeholder names): the two kinds come last, in this
    /// order, in the order of the lists; `parse` gives the facts back.
    @Test func theTextOfFactsWithBothKinds() throws {
        let facts = TargetFacts(
            declaredNames: ["n"], ownSubscriptLabels: ["s"],
            extensionInitializers: [TargetFacts.ExtensionInitializer(type: "T", signature: "(a:)")],
            tupleLabels: ["a", "b"], extensionProperties: ["c", "d"])
        let text =
            "gikh-target-facts 1\ndeclared\tn\nown-subscript\ts\nextension-init\tT\t(a:)\n"
            + "tuple-label\ta\ntuple-label\tb\nextension-property\tc\nextension-property\td\n"
        #expect(facts.text == text)
        #expect(try TargetFacts.parse(text) == facts)
        #expect(TargetFacts(tupleLabels: ["a"]).text == "gikh-target-facts 1\ntuple-label\ta\n")
        #expect(TargetFacts(extensionProperties: ["c"]).text == "gikh-target-facts 1\nextension-property\tc\n")
        #expect(try TargetFacts.parse("gikh-target-facts 1\nextension-property\tc\n") == TargetFacts(extensionProperties: ["c"]))
    }

    /// `parse` refuses the two kinds out of order, before the older kinds, and with a wrong
    /// number of fields.
    @Test(arguments: [
        ("extension-property\tc\ntuple-label\ta\n", 3),
        ("tuple-label\ta\nextension-init\tT\t(a:)\n", 3),
        ("tuple-label\ta\ndeclared\tn\n", 3),
        ("extension-property\tc\nown-subscript\ts\n", 3),
        ("tuple-label\ta\tb\n", 2),
        ("extension-property\n", 2),
        ("tuple-label\t\n", 2),
    ]) func parseRefuses(_ body: String, _ line: Int) throws {
        #expect(throws: TargetFactsError.malformed(line: line)) {
            _ = try TargetFacts.parse("gikh-target-facts 1\n" + body)
        }
    }

    // MARK: M23: R1 does not stand back for a tuple label

    /// A tuple label `y` of the target does not make R1 stand back: `\CGPoint.y` with the
    /// written root is the library's stored property (written in English, reported, `stored at
    /// 8`), while the rootless `\.y` beside it stays the label (R2 stands back).
    @Test(arguments: T0205Programs.tupleLabelAndRoot) func aTupleLabelDoesNotKeepR1Back(_ program: T0193Program) throws {
        try T0193.expectSameMeaning(program)
        let converted = try #require(try T0193.converted(program))
        let main = converted.code["main"] ?? []
        #expect(T0145.has(main, ".y), ") && T0145.has(main, ".y], "), "\(main)")
        #expect(!T0145.has(main, "(\\.y)"), "\(main)")
        #expect(converted.keyPathRows("y").count == 2, "\(converted.rows)")
    }

    /// The same through the facts file, which lists the label as a `tuple-label` only.
    @Test func aTupleLabelIsNoExtensionPropertyInTheFacts() throws {
        let program = T0205Programs.tupleLabelAndRoot[1]
        let facts = try #require(try T0204.facts(program))
        defer { facts.remove() }
        #expect(T0204.values("tuple-label", in: facts.text).count == 2, "\(facts.text)")
        #expect(T0204.values("extension-property", in: facts.text).isEmpty, "\(facts.text)")
        try T0193.expectSameMeaning(program, facts.option)
    }

    // MARK: M17: `_` is no label

    /// An element written `_: Int` and the parameters of function types (`_ value: Int`) declare
    /// no tuple label: the facts have exactly the two labels the program declares, none of them
    /// `_`, and the program means the same.
    @Test func anUnderscoreIsNoTupleLabel() throws {
        let program = T0205Programs.noLabel
        let facts = try #require(try T0204.facts(program))
        defer { facts.remove() }
        let labels = T0204.values("tuple-label", in: facts.text)
        #expect(labels.count == 2 && !labels.contains("_"), "\(labels)")
        #expect(!facts.text.contains("\t_\n"), "\(facts.text)")
        try T0193.expectSameMeaning(program)
        try T0193.expectSameMeaning(program, facts.option)
    }

    // MARK: -

    /// Mode C of `main` writes none of `english` after a dot, and the report has no row for them.
    static func expectNoTupleLabelFallback(
        _ program: T0193Program, _ english: [String], _ extra: [String] = [],
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let converted = try #require(try T0193.converted(program, extra, sourceLocation: sourceLocation), sourceLocation: sourceLocation)
        for word in english {
            for (file, lines) in converted.code {
                #expect(!T0145.has(lines, ".\(word)"), "\(program.name)/\(file): `.\(word)` in Mode C", sourceLocation: sourceLocation)
            }
            let rows = converted.rows.filter { $0.english == word }
            #expect(rows.isEmpty, "\(program.name): \(rows)", sourceLocation: sourceLocation)
        }
    }
}
