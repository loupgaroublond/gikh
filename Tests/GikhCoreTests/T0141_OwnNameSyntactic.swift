// Task 0141, finding F1 of evidence/W07/gen-round-review.md: a regression of task 0130 on the
// syntactic path (`gikh scan` without a build, TL §3.4). Since that fix, `T.member` on a
// framework type gives no `?.T member` row whenever the project declares the NAME `member`
// anywhere: a stored property, a local, a parameter. A model with `var title` hides
// `Font.title`. D-0109 withdraws the rule (D-0107 choice 6).
//
// Pinned (suite `T0141_OwnNameSyntactic`; run with `swift test --filter '\.T0141_'`):
// - an own name hides `T.p` / `T.f(…)` on a framework type `T` only when the project declares a
//   static (or class) member of that name in an extension. The locked T0130_3 tests pin that
//   such a member is left out, for an extension of `T` and for an extension of a protocol
//   reached through a conforming type; one cross-check here;
// - hiding nothing: a stored property, a computed instance property (also in an extension of
//   `T` itself), an instance method, a free function, a global, a local, a parameter, a type,
//   an enum case;
// - hiding nothing: a static member of one of the project's own structs, enums, classes or
//   actors, in its declaration or in an extension of it (type A is not type B, and syntax
//   knows A is no protocol because the project declares it);
// - §3.4's "names declared anywhere in the project" is unchanged for every other form
//   (`x.p`, `x.f()`, `f()`, a type position): controls.
// Not pinned (evidence/W08/0141-tests-report.md §4): an own static member in an extension of
// framework type A against the framework's member of that name on framework type B (the locked
// protocol test needs by-name matching there: syntax cannot tell `extension Collection` from
// `extension Color`); a static member of an extension of a protocol the project declares; an
// instance METHOD in an extension of `T` against `T.f(…)`; members inside `#if`.
//
// Uses the locked helper `T0130.syntacticRows` (rows are `namespace signature kind`).

import Foundation
import Testing
import GikhCore

enum T0141 {
    /// `Tests/Fixtures/T0141`, located from this file.
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/T0141")
        .standardizedFileURL

    static func text(_ relative: String) throws -> String {
        let data = try Data(contentsOf: fixturesDirectory.appending(path: relative))
        guard let text = String(validating: data, as: UTF8.self) else {
            throw W08Failure("Tests/Fixtures/T0141/\(relative) is not UTF-8")
        }
        return text
    }

    static func source(_ relative: String) throws -> SourceText {
        SourceText(text: try text(relative), file: relative)
    }

    /// Records an issue for every row of `present` the scan of `text` lacks and every row of
    /// `absent` it has.
    static func expect(
        _ text: String, has present: [String], lacks absent: [String] = [],
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let rows = try T0130.syntacticRows(text)
        for row in present where !rows.contains(row) {
            Issue.record("a framework member is hidden: no «\(row)»; rows: \(rows.sorted())", sourceLocation: sourceLocation)
        }
        for row in absent where rows.contains(row) {
            Issue.record("reported: «\(row)»; rows: \(rows.sorted())", sourceLocation: sourceLocation)
        }
    }
}

@Suite struct T0141_OwnNameSyntactic {

    // MARK: Fail at the head

    /// The reviewer's reproduction, byte for byte, and its twelve symbols. The head gives eight:
    /// `?.Calendar current`, `?.Date now`, `?.Font title` and `?.UserDefaults standard` are
    /// missing.
    @Test func theReviewersReproductionGivesItsTwelveSymbols() throws {
        let rows = try T0130.syntacticRows([try T0141.source("Review/a.swift")])
        let expected = try T0141.text("Review/expected-rows.txt").split(separator: "\n").map(String.init)
        #expect(expected.count == 12)
        #expect(rows.sorted() == expected.sorted())
    }

    @Test func aStoredPropertyHidesNothing() throws {
        try T0141.expect(
            """
            struct Recipe {
                var title: String
                let standard = 1
                lazy var shared: Int = 2
            }
            final class Store {
                var `default` = 0
            }
            let a = (Font.title, UserDefaults.standard, URLSession.shared, FileManager.default)

            """,
            has: [
                "?.Font title var", "?.UserDefaults standard var", "?.URLSession shared var", "?.FileManager default var",
            ])
    }

    /// Also a computed instance property in an extension of the framework type itself:
    /// `Calendar.current` cannot be an instance property.
    @Test func aComputedInstancePropertyHidesNothing() throws {
        try T0141.expect(
            """
            struct Clock {
                var now: Int { 0 }
            }
            extension Calendar {
                var current: Int { 1 }
            }
            let a = (Date.now, Calendar.current)

            """, has: ["?.Date now var", "?.Calendar current var"])
    }

    @Test func anInstanceMethodOrAFreeFunctionHidesNothing() throws {
        try T0141.expect(
            """
            struct Dice {
                func random(in range: ClosedRange<Int>) -> Int { range.lowerBound }
                func title() -> Int { 0 }
            }
            func now() -> Int { 0 }
            func minimum(of values: [Int]) -> Int { 0 }
            let a = Int.random(in: 1...6)
            let b = (Font.title, Date.now)
            let c = Int.minimum(of: [1])

            """,
            has: ["?.Int random(in:) func", "?.Font title var", "?.Date now var", "?.Int minimum(of:) func"])
    }

    @Test func aGlobalOrALocalHidesNothing() throws {
        try T0141.expect(
            """
            let standard = 3
            var shared: Int { 4 }
            func f(values: [Int]) -> Int {
                let now = 1
                var total = 0
                for current in values { total += current }
                if let title = values.first { total += title }
                guard case let pi = 3 else { return 0 }
                return now + total + pi
            }
            let a = (UserDefaults.standard, URLSession.shared, Date.now, Calendar.current, Font.title, Double.pi)

            """,
            has: [
                "?.UserDefaults standard var", "?.URLSession shared var", "?.Date now var", "?.Calendar current var",
                "?.Font title var", "?.Double pi var",
            ])
    }

    /// A function's, an initializer's, a closure's and an enum case's parameters, by their
    /// first and second names.
    @Test func aParameterHidesNothing() throws {
        try T0141.expect(
            """
            func f(current: Int, at now: Int) -> Int { current + now }
            struct Page {
                var text: String
                init(title: String) { text = title }
            }
            enum Step {
                case moved(standard: Int)
            }
            let g = { (shared: Int) in shared }
            let h: (Int) -> Int = { pi in pi }
            let a = (Calendar.current, Date.now, Font.title, UserDefaults.standard, URLSession.shared, Double.pi)

            """,
            has: [
                "?.Calendar current var", "?.Date now var", "?.Font title var", "?.UserDefaults standard var",
                "?.URLSession shared var", "?.Double pi var",
            ])
    }

    /// An own type, typealias or generic parameter named like a framework type's member type,
    /// reached through the framework type in an expression. (In a type position,
    /// `let c: Calendar.Component`, the row is there at the head too: second test below.)
    @Test func anOwnTypeHidesNoMemberOfAFrameworkType() throws {
        try T0141.expect(
            """
            struct Component {}
            typealias Weight = Int
            func f<Scale>(_ value: Scale) -> Scale { value }
            let a = Calendar.Component.day
            let b = (Font.Weight.bold, Image.Scale.large)

            """, has: ["?.Calendar Component var", "?.Font Weight var", "?.Image Scale var"])
    }

    @Test func anEnumCaseHidesNothing() throws {
        try T0141.expect(
            """
            enum Step {
                case title, now
                case random(in: Int)
            }
            let a = (Font.title, Date.now, Int.random(in: 1...6))

            """, has: ["?.Font title var", "?.Date now var", "?.Int random(in:) func"])
    }

    /// Type A is not type B: a static member of the project's own type, in its declaration or
    /// in an extension of it, is not a member of a framework type.
    @Test func aStaticMemberOfAnOwnTypeHidesNoMemberOfAFrameworkType() throws {
        try T0141.expect(
            """
            struct Theme {
                static let title = 1
                static func random(in range: ClosedRange<Int>) -> Int { range.lowerBound }
            }
            extension Theme {
                static var standard: Int { 2 }
            }
            enum Palette {}
            extension Palette {
                static var current: Int { 3 }
                static func minimum(of values: [Int]) -> Int { 0 }
            }
            final class Session {
                class var shared: Int { 4 }
            }
            actor Clock {}
            extension Clock {
                static let now = 5
            }
            let own = Theme.title + Theme.standard + Palette.current + Session.shared + Clock.now
            let a = (Font.title, UserDefaults.standard, Calendar.current, URLSession.shared, Date.now)
            let b = Int.random(in: 1...6) + Int.minimum(of: [1])

            """,
            has: [
                "?.Font title var", "?.UserDefaults standard var", "?.Calendar current var", "?.URLSession shared var",
                "?.Date now var", "?.Int random(in:) func", "?.Int minimum(of:) func",
            ],
            lacks: ["? Theme type", "? title var", "? standard var", "? current var", "? shared var", "? now var"])
    }

    /// The declarations in another file than the uses; the own static member `Font.recipe` of
    /// the same fixture stays out.
    @Test func declarationsInAnotherFileHideNothing() throws {
        let rows = try T0130.syntacticRows([try T0141.source("TwoFiles/Model.swift"), try T0141.source("TwoFiles/Views.swift")])
        for row in [
            "?.Font title var", "?.Font body var", "?.Font caption var", "?.Calendar current var", "?.FileManager default var",
            "?.URLSession shared var",
        ] {
            #expect(rows.contains(row), "missing «\(row)» in \(rows.sorted())")
        }
        #expect(!rows.contains("?.Font recipe var"), "own member reported: \(rows.sorted())")
    }

    // MARK: Controls (pass at the head)

    /// The cross-check against "nothing is ever own": an own static member of an extension of
    /// the framework type stays out, as `static` or `class`, stored or computed, property or
    /// function, also when the project declares the same name as a stored property, a local and
    /// a parameter elsewhere.
    @Test func anOwnStaticMemberOfAnExtensionOfTheFrameworkTypeIsStillLeftOut() throws {
        try T0141.expect(
            """
            extension Font {
                static let recipe = Font.title
                static var heading: Font { .headline }
                static func sized(_ size: Double) -> Font { .system(size: size) }
            }
            extension UserDefaults {
                class var group: UserDefaults { .standard }
                class func named(_ name: String) -> UserDefaults { .standard }
            }
            struct Recipe {
                var recipe: String
                var heading: String
            }
            func f(group: Int) -> Int { let sized = group; return sized }
            let a = (Font.recipe, Font.heading, Font.sized(12), UserDefaults.group, UserDefaults.named("x"))
            let b = (Font.title, UserDefaults.standard)

            """,
            has: ["?.Font title var", "?.UserDefaults standard var", "? Font type", "? UserDefaults type"],
            lacks: [
                "?.Font recipe var", "?.Font heading var", "?.Font sized(_:) func", "?.UserDefaults group var",
                "?.UserDefaults named(_:) func",
            ])
    }

    /// §3.4's "left out: names declared anywhere in the project" stays as it is for a member
    /// reached through a value, a bare call, a bare name and an own type: the fix narrows
    /// `T.member` on a framework type and nothing else.
    @Test func ownNamesAreStillLeftOutEverywhereElse() throws {
        try T0141.expect(
            """
            struct Recipe {
                var title: String
                func scaled(by factor: Int) -> Recipe { self }
                static let standard = Recipe(title: "")
            }
            func now() -> Int { 0 }
            func f(recipe: Recipe, current: Int) -> Int {
                let shared = recipe.scaled(by: current).title.count + now()
                return shared + Recipe.standard.title.count
            }

            """,
            has: ["? count var", "? String type", "? Int type"],
            lacks: [
                "? title var", "? scaled(by:) func", "? now() func", "? Recipe type", "? standard var", "? recipe var",
                "? current var", "? shared var", "?.Recipe standard var", "?.Recipe init(title:) init",
            ])
    }

    /// A member type of a framework type in a type position is reported whatever the project
    /// declares (the head never looked at own names there).
    @Test func aMemberTypeInATypePositionIsReportedBesideAnOwnTypeOfThatName() throws {
        try T0141.expect(
            """
            struct Component {}
            func f(_ component: Calendar.Component) -> Component { Component() }

            """, has: ["?.Calendar Component type", "? Calendar type"], lacks: ["? Component type"])
    }

    /// Initializers have no such looseness (measured): an own initializer hides `T(<labels>)`
    /// only when declared in an extension of `T`. An initializer of an own type, in its
    /// declaration or in an extension of it, a function, a parameter and a property named like
    /// the labels hide nothing.
    @Test func ownInitializersOfOtherTypesAndOwnNamesHideNoFrameworkInitializer() throws {
        try T0141.expect(
            """
            struct Grid {
                var repeating: Int
                var count: Int
                init(repeating: Int, count: Int) {
                    self.repeating = repeating
                    self.count = count
                }
            }
            extension Grid {
                init(minimumCapacity: Int) { self.init(repeating: 0, count: minimumCapacity) }
            }
            func minimumCapacity(contentsOf url: Int) -> Int { url }
            let a = Array(repeating: 1, count: 2)
            let b = Set<Int>(minimumCapacity: 2)
            let c = Array<Int>.init(repeating: 1, count: 2)
            let d = [Int](repeating: 1, count: 2)
            let e = Grid(repeating: 1, count: 2)
            let g = Grid(minimumCapacity: 2)

            """,
            has: ["?.Array init(repeating:count:) init", "?.Set init(minimumCapacity:) init"],
            lacks: ["?.Grid init(repeating:count:) init", "?.Grid init(minimumCapacity:) init", "? Grid type"])
    }
}
