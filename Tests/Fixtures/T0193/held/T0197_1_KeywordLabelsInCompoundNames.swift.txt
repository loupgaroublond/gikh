// Task 0197 (evidence/W09/0148-lock-change-review.md, required change 3): an argument label that is
// a word of the keyword table keeps its Yiddish word in a declaration (`func move(from:in:for:)` →
// `… אין b …`) and in a call, but inside a compound name (`mover.move(from:in:for:)`) B→C writes
// the keyword's English: the name no longer names the declaration, Mode C does not compile, and the
// fallback report has no row for the English words.
//
// Right is: a label inside a compound name is written exactly as the same label of a call. For a
// function of the program that is the Yiddish word, with no report row.
// Measured on `fadbe12d` (evidence/W09/0193-red-run.log): the tests under "the defect" fail, the
// controls pass.

import Foundation
import GikhCore
import Testing

enum T0197Programs {
    static let failing: [T0193Program] = [
        // The program of the review.
        T0193Program(
            name: "review-mover",
            files: [
                "main": #"""
                struct Mover {
                    func move(from a: Int, in b: Int, for c: Int) -> String { "move \(a) \(b) \(c)" }
                }
                let zz = Mover()
                let zf = zz.move(from:in:for:)
                print(zf(1, 2, 3), zz.move(from: 4, in: 5, for: 6))

                """#
            ], prints: "move 1 2 3 move 4 5 6\n"),
        // One label; two functions that differ only in a keyword label.
        T0193Program(
            name: "single-label-overloads",
            files: [
                "main": #"""
                struct Mover {
                    func go(in a: Int) -> String { "go in \(a)" }
                    func go(for a: Int) -> String { "go for \(a)" }
                    func go(to a: Int) -> String { "go to \(a)" }
                }
                let mover = Mover()
                print(mover.go(in:)(4), mover.go(for:)(5), mover.go(to:)(6))

                """#
            ], prints: "go in 4 go for 5 go to 6\n"),
        // Without a base, with `self`, and as the default value of a parameter.
        T0193Program(
            name: "inside-the-type",
            files: [
                "main": #"""
                struct Mover {
                    func move(from a: Int, in b: Int) -> String { "move \(a) \(b)" }
                    func go(for a: Int) -> String { "go for \(a)" }
                    func run() -> String {
                        let f = move(from:in:)
                        let g = self.go(for:)
                        return f(7, 8) + " " + g(6)
                    }
                }
                print(Mover().run())

                """#
            ], prints: "move 7 8 go for 6\n"),
        // On the type: an unapplied method, a static method, initializers.
        T0193Program(
            name: "on-the-type",
            files: [
                "main": #"""
                struct Mover {
                    var log = "plain"
                    init() {}
                    init(for a: Int) { log = "init for \(a)" }
                    init(in a: Int, for b: Int) { log = "init in \(a) for \(b)" }
                    func move(from a: Int, in b: Int, for c: Int) -> String { "move \(a) \(b) \(c)" }
                    static func make(for a: Int, in b: Int) -> String { "make \(a) \(b)" }
                }
                print(Mover.move(from:in:for:)(Mover())(3, 2, 1), Mover.make(for:in:)(1, 2))
                print(Mover.init(for:)(3).log, Mover.init(in:for:)(1, 2).log, Mover(for: 9).log)

                """#
            ], prints: "move 3 2 1 make 1 2\ninit for 3 init in 1 for 2 init for 9\n"),
        // A free function and an enum case with a payload.
        T0193Program(
            name: "free-function-and-enum-case",
            files: [
                "main": #"""
                enum Step { case walk(for: Int, in: String), stay }
                func top(in a: Int, for b: Int) -> String { "top \(a) \(b)" }
                func text(_ step: Step) -> String {
                    switch step {
                    case .walk(for: let a, in: let b): return "walk \(a) \(b)"
                    case .stay: return "stay"
                    }
                }
                print(top(in:for:)(1, 2), text(Step.walk(for:in:)(1, "x")))

                """#
            ], prints: "top 1 2 walk 1 x\n"),
        // The declaration in one file, the names in another.
        T0193Program(
            name: "two-files",
            files: [
                "Mover": #"""
                struct Mover {
                    func move(from a: Int, in b: Int, for c: Int) -> String { "move \(a) \(b) \(c)" }
                    static func make(default a: Int, where b: Int) -> String { "make \(a) \(b)" }
                }
                func top(if a: Int, is b: Int) -> String { "top \(a) \(b)" }

                """#,
                "main": #"""
                let f = Mover().move(from:in:for:)
                print(f(1, 2, 3), Mover.make(default:where:)(4, 5), top(if:is:)(6, 7))

                """#,
            ], prints: "move 1 2 3 make 4 5 top 6 7\n"),
        // A member of the library with a keyword label: the wrapper is named by its Yiddish label.
        T0193Program(
            name: "library-member",
            files: [
                "main": #"""
                let numbers = [1, 2, 3]
                let find = numbers.first(where:)
                let has = numbers.contains(where:)
                print(try find { $0 > 1 } ?? 0, try has { $0 > 2 }, numbers.first(where: { $0 > 2 }) ?? 0)

                """#
            ], prints: "2 true 3\n"),
        // A requirement of a library protocol: the declaration is written in English (§4.8).
        T0193Program(
            name: "library-requirement",
            files: [
                "main": #"""
                import SwiftUI
                struct Bar: Shape {
                    var log = "bar"
                    func path(in rect: CGRect) -> Path { print("own path", log); return Path() }
                }
                let bar = Bar()
                let make = bar.path(in:)
                _ = make(CGRect())
                _ = bar.path(in: CGRect())
                _ = Bar.path(in:)(Bar(log: "second"))(CGRect())

                """#
            ], prints: "own path bar\nown path bar\nown path second\n"),
    ]

    static let controls: [T0193Program] = [
        // Keyword labels everywhere but in a compound name (review 0148, reason 3, and more).
        T0193Program(
            name: "control-labels-outside-compound-names",
            files: [
                "main": #"""
                struct Grid {
                    subscript(in a: Int, for b: Int) -> String { "grid \(a) \(b)" }
                    subscript(a: Int, default b: Int) -> Int { a + b }
                    func move(from a: Int, in b: Int, for c: Int) -> String { "move \(a) \(b) \(c)" }
                }
                enum Step { case walk(for: Int, in: String), stay }
                enum Mode { case `default`, `in`, `for` }
                func each(_ a: () -> String, in b: () -> String, for c: () -> String) -> String { a() + b() + c() }
                let grid = Grid()
                print(grid[in: 1, for: 2], grid[3, default: 4], grid.move(from: 1, in: 2, for: 3))
                print(each { "a" } in: { "b" } for: { "c" })
                if case let .walk(for: a, in: b) = Step.walk(for: 2, in: "park") { print(a, b) }
                let pick: (_ in: Int, _ for: Int) -> Int = { $0 + $1 }
                let span: (in: Int, for: String) = (in: 1, for: "x")
                print(pick(1, 2), span.in, span.for, Mode.default == .default, Mode.in == .for)

                """#
            ], prints: "grid 1 2 7 move 1 2 3\nabc\n2 park\n3 1 x true false\n"),
        // Compound names whose labels are no keywords.
        T0193Program(
            name: "control-ordinary-compound-names",
            files: [
                "main": #"""
                struct Mover {
                    func move(from a: Int, to b: Int) -> String { "move \(a) \(b)" }
                    static func make(with a: Int) -> String { "make \(a)" }
                }
                print(Mover().move(from:to:)(1, 2), Mover.make(with:)(3))

                """#
            ], prints: "move 1 2 make 3\n"),
        // Keywords that are keywords, beside colons, brackets and parentheses.
        T0193Program(
            name: "control-keywords-stay-keywords",
            files: [
                "main": #"""
                struct Oops: Error {}
                struct Key: Hashable {
                    var id = 1
                    func table() -> [Key: Int] { [self: 1] }
                }
                func show(_ a: Any, default b: Int = 0, in c: Int = 0) -> String { "\(a) \(b) \(c)" }
                let flags = [true: 1, false: 2]
                let maybe: [Int?: Int] = [nil: 2, 1: 3]
                let flag = flags.count > 1
                print(show(flag ? 1 : 2, default: flag ? 3 : 4, in: flag ? 5 : 6), Key().table().count, maybe[nil] ?? 0, flags[true] ?? 0)
                outer: for a in [1, 2, 3] {
                    for b in [1, 2] where a > b {
                        switch b {
                        case 1: continue outer
                        default: break outer
                        }
                    }
                }
                let pairs = [1, 2].map { (a: Int) in (a as Any) is Int ? a : 0 }
                let any: Any = (flag ? pairs : nil) as Any
                if case let x? = any as? [Int] { print(x) }
                do { throw Oops() } catch is Oops { print("caught") } catch { print("other") }

                """#
            ], prints: "1 3 5 1 2 1\n[1, 2]\ncaught\n"),
    ]
}

/// Every word of the keyword table that Swift accepts as an argument label (all but `inout` and
/// the `#` words), each as both labels of a function `fN(w a:w b:)` of the program, named once as
/// `zz.fN(w:w:)` and once called.
enum T0197Labels {
    /// B→C writes these in English inside a compound name today.
    static let reserved = [
        "associatedtype", "class", "deinit", "enum", "extension", "fileprivate", "func", "import", "init", "internal",
        "let", "operator", "precedencegroup", "private", "protocol", "public", "rethrows", "static", "struct",
        "subscript", "typealias", "var", "break", "case", "catch", "continue", "default", "defer", "do", "else",
        "fallthrough", "for", "guard", "if", "in", "repeat", "return", "switch", "throw", "where", "while", "Any", "as",
        "false", "is", "nil", "self", "Self", "super", "throws", "true", "try",
    ]
    /// These stay as written today.
    static let contextual = [
        "borrowing", "consuming", "nonisolated", "open", "await", "associativity", "async", "convenience", "didSet",
        "dynamic", "final", "get", "indirect", "infix", "lazy", "left", "mutating", "none", "nonmutating", "optional",
        "override", "package", "postfix", "precedence", "prefix", "Protocol", "required", "right", "set", "some",
        "Type", "unowned", "weak", "willSet", "actor", "any", "assignment", "consume", "copy", "discard",
        "distributed", "each", "higherThan", "isolated", "lowerThan", "macro", "nonsending", "safe", "sending", "unsafe",
    ]
    static let notLabels = ["inout"]
    static let all = reserved + contextual

    static func program(_ words: [String], name: String) -> T0193Program {
        var lines = ["struct Zz {"]
        var prints = ""
        for (index, word) in words.enumerated() {
            lines.append("    func f\(index)(\(word) a: Int, \(word) b: Int) -> String { \"\(word) \\(a + b)\" }")
        }
        lines += ["}", "let zz = Zz()"]
        for (index, word) in words.enumerated() {
            lines.append("print(zz.f\(index)(\(word):\(word):)(\(index), 1), zz.f\(index)(\(word): 1, \(word): 2))")
            prints += "\(word) \(index + 1) \(word) 3\n"
        }
        return T0193Program(name: name, files: ["main": lines.joined(separator: "\n") + "\n"], prints: prints)
    }

    /// The Mode C code lines of `program(all)`, converted once.
    static let converted: [String]? = try? T0193.converted(program(all, name: "every-keyword"))?.code["main"]

    /// The labels of `fN` in Mode C: where it is declared, in the compound name, in the call.
    static func labels(_ word: String) throws -> (declared: [String], named: [String], called: [String]) {
        let lines = try #require(converted, "the program of every keyword was not converted")
        let index = try #require(all.firstIndex(of: word))
        let declaration = try #require(T0193.between("func f\(index)(", ")", in: lines))
        let name = try #require(T0193.between("print(zz.f\(index)(", ")", in: lines))
        let call = try #require(T0193.between(", zz.f\(index)(", ")", in: lines))
        return (
            declaration.components(separatedBy: ", ").map { String($0.prefix { $0 != " " }) },
            name.split(separator: ":").map(String.init),
            call.components(separatedBy: ", ").map { String($0.prefix { $0 != ":" }) }
        )
    }
}

@Suite(.serialized) struct T0197_1_KeywordLabelsInCompoundNames {

    // MARK: the defect (fails today)

    /// Mode C compiles and prints what the English program prints.
    @Test(arguments: T0197Programs.failing) func modeCCompilesAndMeansTheSame(_ program: T0193Program) throws {
        try T0193.expectSameMeaning(program)
    }

    /// The same without the target's facts (the declaration is in another file).
    @Test func twoFilesWithoutTargetFacts() throws {
        try T0193.expectSameMeaning(T0197Programs.failing[5], [T0145.optOut])
    }

    /// The program of the review, read: the compound name has the labels of the declaration and
    /// of the call, none of them English, and the report names no `in` and no `for`.
    @Test func theNameHasTheLabelsOfTheDeclaration() throws {
        let converted = try #require(try T0193.converted(T0197Programs.failing[0]))
        let main = converted.code["main"] ?? []
        let declared = try #require(T0193.between("func ", ")", in: main)).components(separatedBy: "(").last ?? ""
        let labels = declared.components(separatedBy: ", ").map { String($0.prefix { $0 != " " }) }
        #expect(labels.count == 3)
        let name = try #require(T0193.between("let zf = zz.", ")", in: main)).components(separatedBy: "(").last ?? ""
        #expect(name.split(separator: ":").map(String.init) == labels, "the compound name is \(name)")
        #expect(!T0145.has(main, "in:"))
        #expect(!T0145.has(main, "for:"))
        #expect(converted.rows.filter { ["in", "for", "from"].contains($0.english) }.isEmpty, "\(converted.rows)")
    }

    /// Every reserved word of the keyword table: inside the compound name it is written as in
    /// the call and as in the declaration.
    @Test(arguments: T0197Labels.reserved) func aReservedWordIsWrittenAsInTheCall(_ word: String) throws {
        let labels = try T0197Labels.labels(word)
        #expect(labels.named == labels.called, "\(word): the name has \(labels.named), the call \(labels.called)")
        #expect(labels.named == labels.declared, "\(word): the name has \(labels.named), the declaration \(labels.declared)")
        #expect(!labels.named.contains(word), "\(word) is written in English")
    }

    /// The program of every keyword compiles in Mode C and prints the same.
    @Test func theProgramOfEveryKeywordMeansTheSame() throws {
        try T0193.expectSameMeaning(T0197Labels.program(T0197Labels.all, name: "every-keyword"))
    }

    // MARK: controls (pass today and must keep passing)

    @Test(arguments: T0197Programs.controls) func control_modeCMeansTheSame(_ program: T0193Program) throws {
        try T0193.expectSameMeaning(program)
    }

    @Test(arguments: T0197Labels.contextual) func control_aContextualWordIsWrittenAsInTheCall(_ word: String) throws {
        let labels = try T0197Labels.labels(word)
        // (A→B takes such a label for a name: where the lexicon has no word for it, it is English
        // in Mode B already, and stays.)
        #expect(labels.named == labels.called && labels.named == labels.declared, "\(word): \(labels)")
    }

    /// The two lists are the keyword table of this build: a new keyword must be put in one.
    @Test func control_theListsAreTheKeywordTable() {
        let table = Set(KeywordTable.compiled.rows.map(\.english).filter { !$0.hasPrefix("#") })
        #expect(table == Set(T0197Labels.all + T0197Labels.notLabels))
        #expect(Set(T0197Labels.all).count == T0197Labels.all.count)
    }

    /// The program of the contextual words alone compiles and prints the same today.
    @Test func control_theProgramOfTheContextualWordsMeansTheSame() throws {
        try T0193.expectSameMeaning(T0197Labels.program(T0197Labels.contextual, name: "contextual-keywords"))
    }

    /// The keywords of a program are still written in English and the declarations' labels are
    /// names: nothing but the compound names changes in the program of every keyword.
    @Test func control_declarationsAndCallsOfEveryKeywordKeepTheirLabels() throws {
        for word in T0197Labels.all {
            let labels = try T0197Labels.labels(word)
            #expect(labels.called == labels.declared, "\(word): \(labels)")
            #expect(labels.declared.count == 2, "\(word): \(labels)")
            if T0197Labels.reserved.contains(word) { #expect(!labels.declared.contains(word), "\(word): \(labels)") }
        }
    }
}
