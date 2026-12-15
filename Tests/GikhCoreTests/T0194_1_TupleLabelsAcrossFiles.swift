// Task 0194 (review 0177, F2; docs/b-to-c.md §4.17, R2): a tuple label keeps its Yiddish word in
// Mode C wherever it is declared (no rule renames it). R2 stands back for the labels of the tuple
// types and tuple literals of the same file only, so a key-path component that names a label
// declared in ANOTHER file of the target is written with the English name of a library member of
// that word, and Mode C does not compile.
//
// Everything goes through the commands (`to-hybrid` computing the target's facts, and the two steps
// `target-facts` + `--target-facts`), because how the fix carries the labels is its own choice.
// Measured on `fadbe12d` (evidence/W09/0193-red-run.log): the tests under "the defect" fail, the
// controls pass.

import Foundation
import Testing

enum T0194Programs {
    static let failing: [T0193Program] = [
        // The program of the review, with a library value of the same word beside it.
        T0193Program(
            name: "review-f2",
            files: [
                "Types": #"""
                typealias Stat = (count: Int, name: String)
                func stats() -> [(count: Int, title: String)] { [(3, "x")] }

                """#,
                "main": #"""
                let all: [Stat] = [(1, "a"), (2, "b")]
                print(all.map(\.count))
                print(stats().map(\.count))
                print(["abc"].map(\.count))

                """#,
            ], prints: "[1, 2]\n[3]\n[3]\n", kept: ["count"]),
        // A tuple typealias; the root written as the alias; a member access beside the literal.
        T0193Program(
            name: "typealias-and-written-root",
            files: [
                "Types": "typealias Stat = (count: Int, last: String)\n",
                "main": #"""
                let all: [Stat] = [(1, "a"), (2, "b")]
                print(all.map(\.count), all.map(\Stat.last), all.map { $0.count })

                """#,
            ], prints: "[1, 2] [\"a\", \"b\"] [1, 2]\n", kept: ["count", "last"]),
        T0193Program(
            name: "function-result",
            files: [
                "Types": "func stats() -> [(count: Int, isEmpty: String)] { [(3, \"x\")] }\n",
                "main": #"""
                print(stats().map(\.count), stats().map(\.isEmpty))

                """#,
            ], prints: "[3] [\"x\"]\n", kept: ["count", "isEmpty"]),
        // The type of a stored property, with a tuple inside the tuple.
        T0193Program(
            name: "stored-property-nested-tuple",
            files: [
                "Types": #"""
                struct Box {
                    var pair: (first: Int, second: (last: String, indices: Int)) = (1, ("z", 9))
                }

                """#,
                "main": #"""
                print([Box()].map(\.pair.first), [Box()].map(\.pair.second.last), [Box()].map(\Box.pair.second.indices))

                """#,
            ], prints: "[1] [\"z\"] [9]\n", kept: ["first", "last", "indices"]),
        // Typealiases of typealiases: every component of the path is a label of another file.
        T0193Program(
            name: "nested-typealiases",
            files: [
                "Types": #"""
                typealias Inner = (count: Int, last: String)
                typealias Outer = (first: Inner, isEmpty: (description: String, count: Int))

                """#,
                "main": #"""
                let all: [Outer] = [((1, "a"), ("d", 2))]
                print(all.map(\.first.count), all.map(\.first.last), all.map(\.isEmpty.description), all.map(\.isEmpty.count))

                """#,
            ], prints: "[1] [\"a\"] [\"d\"] [2]\n", kept: ["first", "count", "last", "isEmpty", "description"]),
        // A tuple literal of another file (no tuple type is written anywhere).
        T0193Program(
            name: "tuple-literal",
            files: [
                "Types": "let seed = (count: 7, first: 8)\n",
                "main": #"""
                print([seed].map(\.count), [seed].map(\.first))

                """#,
            ], prints: "[7] [8]\n", kept: ["count", "first"]),
        // The label inside a generic argument, an optional and a closure's parameter type.
        T0193Program(
            name: "generic-argument-optional-closure-type",
            files: [
                "Types": #"""
                struct Store {
                    var rows: Array<(count: Int, last: Int)?> = [(1, 2)]
                }
                func each(_ body: ((first: Int, isEmpty: Int)) -> Void) { body((5, 6)) }

                """#,
                "main": #"""
                print(Store().rows.map(\.?.count), Store().rows.map(\.?.last))
                each { print([$0].map(\.first), [$0].map(\.isEmpty)) }

                """#,
            ], prints: "[Optional(1)] [Optional(2)]\n[5] [6]\n", kept: ["count", "last", "first", "isEmpty"]),
        // Three files, the declaration under `#if`; the file in the middle has labels of its own.
        T0193Program(
            name: "three-files-under-if",
            files: [
                "Types": #"""
                #if true
                typealias Stat = (count: Int, last: String)
                #endif

                """#,
                "Report": #"""
                func counts(_ all: [Stat]) -> [Int] { all.map(\.count) }
                func ends(_ all: [Stat]) -> [(first: String, isEmpty: Bool)] { all.map { (first: $0.last, isEmpty: false) } }

                """#,
                "main": #"""
                let all: [Stat] = [(1, "a"), (2, "b")]
                print(counts(all), all.map(\.last), ends(all).map(\.first), ends(all).map(\.isEmpty))

                """#,
            ], prints: "[1, 2] [\"a\", \"b\"] [\"a\", \"b\"] [false, false]\n", kept: ["count", "last", "first", "isEmpty"]),
    ]

    static let controls: [T0193Program] = [
        // Everything in one file.
        T0193Program(
            name: "control-one-file",
            files: [
                "main": #"""
                typealias Stat = (count: Int, last: (first: String, isEmpty: Int))
                let all: [Stat] = [(1, ("a", 3)), (2, ("b", 4))]
                print(all.map(\.count), all.map(\.last.first), all.map(\Stat.last.isEmpty))

                """#
            ], prints: "[1, 2] [\"a\", \"b\"] [3, 4]\n", kept: ["count", "last", "first", "isEmpty"]),
        // A member access that is not in a key path, the label in another file.
        T0193Program(
            name: "control-member-access-two-files",
            files: [
                "Types": "typealias Stat = (count: Int, last: String)\n",
                "main": #"""
                let all: [Stat] = [(1, "a"), (2, "b")]
                print(all.map { $0.count }, all[0].last)

                """#,
            ], prints: "[1, 2] a\n"),
    ]

    /// A parameter label of another file is not a tuple label and not a declared name (§4.9a): R2
    /// still writes the library's member in English.
    static let parameterLabel = T0193Program(
        name: "control-parameter-label",
        files: [
            "Other": "func take(count: Int, first: Int) -> Int { count + first }\n",
            "main": #"""
            print(["ab"].map(\.count), [[1]].map(\.first), take(count: 1, first: 2))

            """#,
        ], prints: "[2] [Optional(1)] 3\n")
}

@Suite(.serialized) struct T0194_1_TupleLabelsAcrossFiles {

    // MARK: the defect (fails today)

    /// Mode C compiles and prints what the English program prints.
    @Test(arguments: T0194Programs.failing) func modeCCompilesAndMeansTheSame(_ program: T0193Program) throws {
        try T0193.expectSameMeaning(program)
    }

    /// No literal of Mode C ends in the English word, and the report has no `key-path` row for it.
    @Test(arguments: T0194Programs.failing) func theLabelStaysYiddishAndIsNotReported(_ program: T0193Program) throws {
        try T0193_1_ExtensionMembersUnderIf.expectKept(program)
    }

    /// `gikh target-facts` then `to-hybrid --target-facts` (what the build plugin does) gives the
    /// same Mode C as the one command, and it carries the labels.
    @Test func theTwoStepsCarryTheLabels() throws {
        let program = T0194Programs.failing[1]
        let work = T0145.Work(root: try W08R.temporaryDirectory("t0194"))
        defer { work.remove() }
        _ = try T0193.write(program, in: work.root)
        try T0145.gikh(["to-yiddish", "a", "-o", "b"], in: work)
        try T0145.gikh(["to-hybrid", "b", "-o", "one"], in: work)
        try T0145.twoSteps(["b"], into: "two", in: work)
        try T0145.expectSameFiles(work.root.appending(path: "two"), work.root.appending(path: "one"), count: 4, "two steps")
        let main = try T0145.code(work.root.appending(path: "two/main.swift"))
        #expect(!T0145.has(main, ".count)"))
        #expect(!T0145.has(main, ".last)"))
    }

    // MARK: controls (pass today and must keep passing)

    @Test(arguments: T0194Programs.controls) func control_modeCMeansTheSame(_ program: T0193Program) throws {
        try T0193.expectSameMeaning(program)
        try T0193_1_ExtensionMembersUnderIf.expectKept(program)
    }

    /// The opt-out is documented (§4.17, "Under `--no-target-facts`"): only the file's own
    /// declarations stand back, so the English name is written and reported.
    @Test func control_withoutTargetFactsOnlyTheFileStandsBack() throws {
        let converted = try #require(try T0193.converted(T0194Programs.failing[1], [T0145.optOut]))
        #expect(T0145.has(converted.code["main"] ?? [], ".count)"))
        #expect(converted.keyPathRows("count").count == 1, "\(converted.rows)")
    }

    /// A parameter label in another file does not make R2 stand back.
    @Test func control_aParameterLabelOfAnotherFileIsNotATupleLabel() throws {
        let program = T0194Programs.parameterLabel
        try T0193.expectSameMeaning(program)
        let converted = try #require(try T0193.converted(program))
        let main = converted.code["main"] ?? []
        #expect(T0145.has(main, "(\\.count)"))
        #expect(T0145.has(main, "(\\.first)"))
        #expect(converted.keyPathRows("count").count == 1 && converted.keyPathRows("first").count == 1, "\(converted.rows)")
    }
}
