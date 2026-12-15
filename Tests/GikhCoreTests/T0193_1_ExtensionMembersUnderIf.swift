// Task 0193 (review 0177, F1; docs/b-to-c.md §4.17, R1; D-0135 choice 4): a property that the file
// declares in an extension of a library type, inside `#if … #endif`, is the program's own member.
// R1 must stand back for it as it does for a direct member: `\CGPoint.y` written with the English
// name silently means the library's member, and the program prints something else.
//
// The programs are in `T0193Programs`; helpers in T0193Support. Measured on `fadbe12d`
// (evidence/W09/0193-red-run.log): the tests under "the defect" fail, the controls pass.

import Foundation
import Testing

enum T0193Programs {
    static let point = "CGPoint(x: 1, y: 2)"

    /// The defect: Mode C prints the library's member today.
    static let failing: [T0193Program] = [
        // The program of the review, unchanged.
        T0193Program(
            name: "review-f1",
            files: [
                "main": #"""
                import SwiftUI
                extension EnvironmentValues {
                    #if true
                    var dismiss: Int { 1 }
                    #endif
                }
                extension CGPoint {
                    #if true
                    var y: String { "own y" }
                    #endif
                }
                print(EnvironmentValues()[keyPath: \EnvironmentValues.dismiss])
                print(CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y])

                """#
            ], prints: "1\nown y\n", kept: ["dismiss", "y"]),
        T0193Program(
            name: "if-true-standard-library",
            files: [
                "main": #"""
                extension String {
                    #if true
                    var count: String { "own count" }
                    #endif
                }
                print("abc"[keyPath: \String.count])

                """#
            ], prints: "own count\n", kept: ["count"]),
        // The member in `#else`; the member of the branch that is not compiled has the name of
        // another library member (`x`), which reads the same either way.
        T0193Program(
            name: "else-branch",
            files: [
                "main": #"""
                import Foundation
                extension CGPoint {
                    #if false
                    var x: String { "never" }
                    #else
                    var y: String { "own y" }
                    #endif
                }
                print(CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y])
                print(CGPoint(x: 1, y: 2)[keyPath: \CGPoint.x])

                """#
            ], prints: "own y\n1.0\n", kept: ["y"]),
        T0193Program(
            name: "elseif-branch",
            files: [
                "main": #"""
                import Foundation
                extension CGPoint {
                    #if false
                    var x: String { "never" }
                    #elseif true
                    var y: String { "own y" }
                    #else
                    var x: String { "never either" }
                    #endif
                }
                print(CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y])

                """#
            ], prints: "own y\n", kept: ["y"]),
        // Two levels of `#if`, and the literal stands above the extension.
        T0193Program(
            name: "nested-if-literal-first",
            files: [
                "main": #"""
                import Foundation
                print(CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y])
                extension CGPoint {
                    func describe() -> String { "point" }
                    #if true
                    #if true
                    var y: String { "own y" }
                    #endif
                    #endif
                }

                """#
            ], prints: "own y\n", kept: ["y"]),
        // Conditions B→C cannot evaluate, a member in each branch, two members in one branch.
        T0193Program(
            name: "conditions-the-tool-cannot-evaluate",
            files: [
                "main": #"""
                import Foundation
                extension CGPoint {
                    #if DEBUG
                    var x: Int { 0 }
                    #else
                    var x: String { "own x" }
                    #endif
                    #if os(Linux)
                    var y: String { "linux y" }
                    #elseif canImport(Foundation)
                    func describe() -> String { "point" }
                    var y: String { "own y" }
                    #endif
                }
                print(CGPoint(x: 1, y: 2)[keyPath: \CGPoint.x], CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y])

                """#
            ], prints: "own x own y\n", kept: ["x", "y"]),
        // The member under `#if` in the second extension of the file; the first has none.
        T0193Program(
            name: "second-extension-and-a-chain",
            files: [
                "main": #"""
                import Foundation
                extension CGPoint { func describe() -> String { "point" } }
                extension CGPoint {
                    #if true
                    var y: String { "ab" }
                    #endif
                }
                print([CGPoint(x: 1, y: 2)].map(\CGPoint.y.count))

                """#
            ], prints: "[2]\n", kept: ["y"]),
    ]

    /// Right today.
    static let controls: [T0193Program] = [
        // Without `#if` (the locked `aMemberTheFileDeclaresInAnExtensionStaysYiddish`, run).
        T0193Program(
            name: "control-direct-member",
            files: [
                "main": #"""
                import Foundation
                extension CGPoint { var y: String { "own y" } }
                print(CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y])

                """#
            ], prints: "own y\n", kept: ["y"]),
        // The whole extension under `#if`.
        T0193Program(
            name: "control-extension-under-if",
            files: [
                "main": #"""
                import Foundation
                #if true
                extension CGPoint {
                    var y: String { "own y" }
                }
                #endif
                print(CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y])

                """#
            ], prints: "own y\n", kept: ["y"]),
        // A condition that is false: the own member does not exist and both names read the
        // library's value. Which name Mode C writes is not pinned (report, choice 1).
        T0193Program(
            name: "control-false-condition",
            files: [
                "main": #"""
                import Foundation
                extension CGPoint {
                    #if false
                    var y: String { "own y" }
                    #endif
                }
                print(CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y])

                """#
            ], prints: "2.0\n"),
        // Members of a type of the program, in its body and in its extension, under `#if`.
        T0193Program(
            name: "control-own-type-one-file",
            files: [
                "main": #"""
                struct Shelf {
                    var books = ["a", "b"]
                    #if true
                    var count: String { "own count" }
                    var first: String { "own first" }
                    #endif
                }
                extension Shelf {
                    #if true
                    var isEmpty: String { "own isEmpty" }
                    #endif
                }
                let shelves = [Shelf()]
                print(shelves.map(\.count), shelves.map(\Shelf.first), shelves.map(\.isEmpty), shelves.map(\.books.count))

                """#
            ], prints: "[\"own count\"] [\"own first\"] [\"own isEmpty\"] [2]\n", kept: ["count", "first", "isEmpty"]),
        T0193Program(
            name: "control-own-type-two-files",
            files: [
                "Shelf": #"""
                struct Shelf {
                    var books = ["a", "b"]
                    #if true
                    var count: String { "own count" }
                    #else
                    var first: String { "never" }
                    #endif
                }
                extension Shelf {
                    #if true
                    var isEmpty: String { "own isEmpty" }
                    #endif
                }

                """#,
                "main": #"""
                let shelves = [Shelf()]
                print(shelves.map(\.count), shelves.map(\Shelf.isEmpty), shelves.map(\.books.count))

                """#,
            ], prints: "[\"own count\"] [\"own isEmpty\"] [2]\n", kept: ["count", "isEmpty"]),
    ]

    /// What is not a member of the extension must not make R1 stand back: a nested type's
    /// property, a local of a method, a closure's local, each under `#if`. The English key path
    /// is the stored property's (`zzProbe`), and Mode C's must be.
    static let notMembers = T0193Program(
        name: "control-not-members-of-the-extension",
        files: [
            "main": #"""
            import Foundation
            extension CGPoint {
                #if true
                struct Inner { var y = "inner y" }
                func local() -> String {
                    #if true
                    let y = "local y"
                    #endif
                    return y
                }
                func closure() -> String {
                    let make = { () -> String in
                        #if true
                        let y = "closure y"
                        #endif
                        return y
                    }
                    return make()
                }
                #endif
            }
            let point = CGPoint(x: 1, y: 2)
            print(zzProbe(\CGPoint.y), point[keyPath: \CGPoint.y], CGPoint.Inner().y, point.local(), point.closure())

            """#
        ], prints: "stored at 8 2.0 inner y local y closure y\n")

    /// R1 (b): the root from dictionary 5's `key-path-roots:` (an attribute, a method call).
    static let roots = T0193Program(
        name: "roots-from-dictionary-5",
        files: [
            "main": #"""
            import SwiftUI
            extension EnvironmentValues {
                #if true
                var dismiss: Int { 1 }
                #else
                var layoutDirection: Int { 2 }
                #endif
            }
            struct Book: View {
                @Environment(\.dismiss) var title
                var body: some View { Text("a").environment(\.layoutDirection, 3) }
            }

            """#
        ], prints: "", kept: ["dismiss", "layoutDirection"])
}

@Suite(.serialized) struct T0193_1_ExtensionMembersUnderIf {

    // MARK: the defect (fails today)

    /// The English program and Mode C print the same.
    @Test(arguments: T0193Programs.failing) func modeCMeansTheOwnMember(_ program: T0193Program) throws {
        try T0193.expectSameMeaning(program)
    }

    /// The component keeps the name the extension declares, no English name stands in the literal,
    /// and the report has no `key-path` row for it.
    @Test(arguments: T0193Programs.failing) func theComponentStaysYiddishAndIsNotReported(_ program: T0193Program) throws {
        try Self.expectKept(program)
    }

    /// The same for a root that dictionary 5 gives: `@Environment(\.dismiss)` and
    /// `.environment(\.layoutDirection, …)` beside own members of those names under `#if`/`#else`.
    @Test func aRootFromDictionary5StandsBackToo() throws {
        try Self.expectKept(T0193Programs.roots)
    }

    /// With `--no-target-facts` too: the rule reads the file, not the facts.
    @Test func withoutTargetFactsToo() throws {
        try T0193.expectSameMeaning(T0193Programs.failing[2], [T0145.optOut])
        try Self.expectKept(T0193Programs.failing[2], [T0145.optOut])
    }

    // MARK: controls (pass today and must keep passing)

    @Test(arguments: T0193Programs.controls) func control_modeCMeansTheSame(_ program: T0193Program) throws {
        try T0193.expectSameMeaning(program)
    }

    @Test(arguments: T0193Programs.controls) func control_theComponentStaysYiddish(_ program: T0193Program) throws {
        try Self.expectKept(program)
    }

    /// A nested type's property and locals under `#if` inside the extension are not its members:
    /// the key path stays the stored property's, written in English, with its report rows.
    @Test func control_whatIsNotAMemberDoesNotStandBack() throws {
        try T0193.expectSameMeaning(T0193Programs.notMembers)
        let converted = try #require(try T0193.converted(T0193Programs.notMembers))
        let main = converted.code["main"] ?? []
        #expect(T0145.has(main, ".y), "))
        #expect(T0145.has(main, ".y], "))
        #expect(converted.keyPathRows("y").count == 2, "\(converted.rows)")
    }

    /// In the branch that is not compiled of `else-branch` the member is `x`; the other literal
    /// of that program (`\CGPoint.x`) reads the library's `x` in English and in Mode C. Covered by
    /// `modeCMeansTheOwnMember`; here only that a file without any extension member still gets
    /// its English names (the rule is not switched off by `#if` elsewhere in the file).
    @Test func control_anIfElsewhereInTheFileChangesNothing() throws {
        let program = T0193Program(
            name: "control-if-elsewhere",
            files: [
                "main": #"""
                import Foundation
                struct Other {
                    #if true
                    var y = "other y"
                    #endif
                }
                #if true
                func free() -> String { "free" }
                #endif
                print(zzProbe(\CGPoint.y), CGPoint(x: 1, y: 2)[keyPath: \CGPoint.y], Other().y, free())

                """#
            ], prints: "stored at 8 2.0 other y free\n")
        try T0193.expectSameMeaning(program)
        let converted = try #require(try T0193.converted(program))
        #expect(converted.keyPathRows("y").count == 2, "\(converted.rows)")
    }

    // MARK: -

    /// No literal of the program's Mode C ends in one of `program.kept` (`.y]`, `.y)`, `.y.`,
    /// `.y,`), the report has no `key-path` row for them, and B→C→B is exact (in `convert`).
    static func expectKept(
        _ program: T0193Program, _ extra: [String] = [], sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let converted = try #require(try T0193.converted(program, extra, sourceLocation: sourceLocation), sourceLocation: sourceLocation)
        for english in program.kept {
            for (file, lines) in converted.code {
                for end in ["]", ")", ".", ","] {
                    #expect(
                        !T0145.has(lines, ".\(english)\(end)"), "\(program.name)/\(file): `.\(english)\(end)` in Mode C",
                        sourceLocation: sourceLocation)
                }
            }
            #expect(converted.keyPathRows(english).isEmpty, "\(program.name): \(converted.keyPathRows(english))", sourceLocation: sourceLocation)
        }
    }
}
