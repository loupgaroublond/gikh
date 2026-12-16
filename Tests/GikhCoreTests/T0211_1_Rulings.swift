// Task 0211: the orchestrator's rulings (tentative, D-0161) on what the review of the 0204 fix
// found (evidence/W09/0204-review.md, F1 and F2; docs/b-to-c.md §4.18).
//
//  1. F1 (a), widened by the orchestrator: the label rule of §4.18 does not apply anywhere in a
//     TARGET in which any file imports a module the library does not know (an extension member of
//     an imported module is visible in every file of the target): an English-standing member name may be that module's own. The program stays as
//     before the rule. Never a Mode C that compiles and calls the library's member where the
//     English program calls the other module's.
//  2. F1 (b): under `--no-target-facts` the rule does not apply at all.
//  3. F2: an own member with a labelled variadic parameter keeps its Yiddish label.
//
// Measured on `mswssuok` (evidence/W09/0211-red-run.log), where none of the three is implemented:
// every test fails except those whose name begins with `control_`.

import Foundation
import Testing

enum T0211Rulings {
    static let ownDrop = #"""
        extension Array {
            public func drop(while test: (Element) -> Bool) -> [String] { ["the program's own drop"] }
        }
        public func zzShow(_ x: Any) { print(x) }
        public struct Bag {
            public init() {}
            public func zzq(for n: Int) -> String { "Bag.zzq \(n)" }
        }

        """#

    /// The review's two-module program (F1 a).
    static let review = T0211.Project(
        name: "review-f1-two-modules",
        library: ["ZzLib": ownDrop],
        program: [
            "main": #"""
            import Foundation
            import ZzLib
            let xs = [3, 1, 2]
            zzShow(xs.drop(while: { $0 > 2 }))

            """#
        ], prints: "[\"the program\\'s own drop\"]\n")

    /// The same member named by a compound name. `try`: the library's member of that name rethrows, so
    /// without it the compiler would refuse the wrong reading for that reason alone.
    static let compoundName = T0211.Project(
        name: "two-modules-compound-name",
        library: ["ZzLib": ownDrop],
        program: [
            "main": #"""
            import ZzLib
            let xs = [3, 1, 2]
            let dropper = xs.drop(while:)
            zzShow(try dropper { $0 > 2 })

            """#
        ], prints: "[\"the program\\'s own drop\"]\n")

    /// The import stands in another file of the target than the call. An extension member of an
    /// imported module is visible in every file of the target, so the English program calls the
    /// module's member here too: the rule stands back in the whole target.
    static let importElsewhere = T0211.Project(
        name: "two-modules-import-in-another-file",
        library: ["ZzLib": ownDrop],
        program: [
            "Other": #"""
            import ZzLib
            func show(_ x: Any) { zzShow(x) }

            """#,
            "main": #"""
            let xs = [3, 1, 2]
            show(xs.drop(while: { $0 > 2 }))

            """#,
        ], prints: "[\"the program\\'s own drop\"]\n")

    /// An own member of the other module that the library has no namesake of (review F3, third
    /// case): before the rule it compiled and meant the same.
    static let moduleMember = T0211.Project(
        name: "two-modules-own-member",
        library: ["ZzLib": ownDrop],
        program: [
            "main": #"""
            import ZzLib
            zzShow(Bag().zzq(for: 1))
            zzShow(Bag().zzq(for:)(2))

            """#
        ], prints: "Bag.zzq 1\nBag.zzq 2\n")

    /// The harness: a two-module project that names no English-standing member with a label.
    static let plain = T0211.Project(
        name: "control-two-modules-no-label",
        library: ["ZzLib": ownDrop],
        program: [
            "main": #"""
            import Foundation
            import ZzLib
            let xs = [3, 1, 2]
            zzShow(xs.count)

            """#
        ], prints: "3\n")

    /// Only modules the library knows: the labels are still restored.
    static let knownModules = T0193Program(
        name: "control-known-modules",
        files: [
            "main": #"""
            import Foundation
            import SwiftUI
            let xs = [3, 1, 2]
            print(Array(xs.drop(while: { $0 > 2 })), Array(Data([1, 2, 3]).subdata(in: 1..<3)))

            """#
        ], prints: "[1, 2] [2, 3]\n")

    /// F1 (b): the review's two files of one target.
    static let twoFiles = T0193Program(
        name: "review-f1-two-files",
        files: [
            "Lib": #"""
            extension Array {
                func drop(while test: (Element) -> Bool) -> [String] { ["the program's own drop"] }
            }

            """#,
            "main": #"""
            let xs = [3, 1, 2]
            print(xs.drop(while: { $0 > 2 }))
            let dropper = xs.drop(while:)
            print(try dropper { $0 > 2 })

            """#,
        ], prints: "[\"the program\\'s own drop\"]\n[\"the program\\'s own drop\"]\n")

    /// One file, only the library's member.
    static let libraryOnly = T0193Program(
        name: "library-member-one-file",
        files: [
            "main": #"""
            let xs = [3, 1, 2]
            print(Array(xs.drop(while: { $0 > 2 })), 3.advanced(by: 2))

            """#
        ], prints: "[1, 2] 5\n")

    /// F2: an own member with a labelled variadic parameter.
    static let variadic: [T0193Program] = [
        T0193Program(
            name: "review-f2-one-file",
            files: [
                "main": #"""
                struct Bag { func zzq(items: Int...) -> String { "zzq \(items.count)" } }
                print(Bag().zzq(items: 1, 2, 3))

                """#
            ], prints: "zzq 3\n"),
        T0193Program(
            name: "labelled-variadic-in-another-file",
            files: [
                "Bag": #"""
                struct Bag {
                    func zzq(items: Int...) -> String { "zzq \(items.count)" }
                    func zzr(from start: Int, items: Int..., by step: Int = 1) -> Int { start + items.count * step }
                    static func zzs(_ first: Int, items: String...) -> Int { first + items.count }
                }

                """#,
                "main": #"""
                let bag = Bag()
                print(bag.zzq(items: 1, 2, 3), bag.zzq(items: 4), bag.zzq())
                print(bag.zzr(from: 1, items: 2, 3), bag.zzr(from: 1, items: 2, 3, 4, by: 2), Bag.zzs(1, items: "a", "b"))

                """#,
            ], prints: "zzq 3 zzq 1 zzq 0\n3 7 3\n"),
    ]
}

@Suite(.serialized) struct T0211_1_Rulings {

    // MARK: ruling 1, another module (fails today)

    /// The English project prints the module's own member; Mode C prints the same or is refused
    /// by the compiler. Never another output.
    @Test(arguments: [T0211Rulings.review, T0211Rulings.compoundName, T0211Rulings.importElsewhere])
    func anOwnMemberOfAnotherModuleIsNeverReplacedByTheLibrarys(_ project: T0211.Project) throws {
        let got = try T0211.outcomes(project)
        T0211.expectSameOrRefused(project.name, prints: project.prints, english: got.english, modeC: got.modeC)
    }

    /// In a target where some file imports a module the library does not know (the call's own file
    /// or another), the rule writes nothing: no row of class `untranslated`, and no English label
    /// in the call.
    @Test(arguments: [T0211Rulings.review, T0211Rulings.compoundName, T0211Rulings.importElsewhere])
    func whereAnUnknownModuleIsImportedTheRuleDoesNotApply(_ project: T0211.Project) throws {
        let converted = try #require(try T0211.outcomes(project).converted)
        #expect(converted.restored.isEmpty, "\(converted.restored)")
        for line in converted.code["main"] ?? [] { #expect(try T0204.count("while", in: line) == 0, "\(line)") }
    }

    /// An own member of the other module, which the library has no namesake of, stays as before
    /// the rule: Mode C compiles and means the same, and nothing is reported.
    @Test func aMemberOfTheOtherModuleKeepsItsLabel() throws {
        let project = T0211Rulings.moduleMember
        let got = try T0211.outcomes(project)
        #expect(got.english == .printed(project.prints), "\(got.english)")
        #expect(got.modeC == .printed(project.prints), "\(got.modeC)")
        #expect(got.converted?.restored.isEmpty == true, "\(String(describing: got.converted?.restored))")
    }

    // MARK: ruling 2, the opt-out (fails today)

    /// The review's two files under `--no-target-facts`: the same output or a refusal by the
    /// compiler, never another output.
    @Test func underTheOptOutAnOwnMemberOfAnotherFileIsNeverReplaced() throws {
        let program = T0211Rulings.twoFiles
        let got = try T0193.outcomes(program, [T0145.optOut])
        T0211.expectSameOrRefused(program.name, prints: program.prints, english: got.english, modeC: got.modeC)
    }

    /// Under `--no-target-facts` the rule does not apply at all: nothing is restored, also in a
    /// program of one file that names only the library's member. Its Mode C is then refused by
    /// the compiler, as before the rule.
    @Test(arguments: [T0211Rulings.libraryOnly, T0211Rulings.twoFiles])
    func underTheOptOutTheRuleDoesNotApply(_ program: T0193Program) throws {
        let converted = try #require(try T0211.converted(program, [T0145.optOut]))
        #expect(converted.restored.isEmpty, "\(converted.restored)")
        for (_, lines) in converted.code {
            for line in lines {
                #expect(try T0204.count("while", in: line) == 0 && T0204.count("by", in: line) == 0, "\(line)")
            }
        }
        try T0204.expectRoundTrips(program, [T0145.optOut])
        let got = try T0193.outcomes(program, [T0145.optOut])
        T0211.expectSameOrRefused(program.name, prints: program.prints, english: got.english, modeC: got.modeC)
    }

    // MARK: ruling 3, a labelled variadic (fails today)

    /// The own member keeps its Yiddish label: Mode C compiles and means the same, B→C→B and B→A
    /// are exact, and no label of it is reported as a missing symbol.
    @Test(arguments: T0211Rulings.variadic) func anOwnLabelledVariadicKeepsItsLabel(_ program: T0193Program) throws {
        try T0193.expectSameMeaning(program)
        try T0204.expectRoundTrips(program)
        let converted = try #require(try T0211.converted(program))
        #expect(converted.restored.isEmpty, "\(converted.restored)")
        for line in converted.code["main"] ?? [] {
            #expect(try T0204.count("items", in: line) == 0 && T0204.count("from", in: line) == 0, "\(line)")
        }
    }

    // MARK: controls (pass today and must keep passing)

    /// The harness builds a project of two modules: one that names no English-standing member
    /// with a label compiles and means the same.
    @Test func control_aProjectOfTwoModulesCompiles() throws {
        let project = T0211Rulings.plain
        let got = try T0211.outcomes(project)
        #expect(got.english == .printed(project.prints), "\(got.english)")
        #expect(got.modeC == .printed(project.prints), "\(got.modeC)")
    }

    /// A file that imports only modules the library knows still gets its labels restored, one
    /// `untranslated` row for each.
    @Test func control_knownModulesStillGetTheirLabels() throws {
        let program = T0211Rulings.knownModules
        try T0193.expectSameMeaning(program)
        let converted = try #require(try T0211.converted(program))
        #expect(T0211.restored(converted) == ["4 while", "4 in"], "\(converted.restored)")
    }

    /// With the facts the review's two files mean the same (the rule stands back for the own
    /// member of the other file), and nothing is restored.
    @Test func control_withTheFactsTheOwnMemberOfAnotherFileIsMeant() throws {
        let program = T0211Rulings.twoFiles
        try T0193.expectSameMeaning(program)
        let converted = try #require(try T0211.converted(program))
        #expect(converted.restored.isEmpty, "\(converted.restored)")
    }
}
