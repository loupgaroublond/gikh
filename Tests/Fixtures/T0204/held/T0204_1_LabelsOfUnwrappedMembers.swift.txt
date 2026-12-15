// Task 0204 (review of 0193/0194/0197, F1; D-0157 "accepted regression"): a library member that
// the wrapper library does not wrap keeps its English name in Mode B (the lexicon has no word for it), but
// English→Yiddish translates its argument labels, and nothing writes them back. Mode C then has
// `xs.drop(<Yiddish>:)`, in a call and in a compound name, and the compiler refuses it.
//
// The design does not say which step repairs this: English→Yiddish (do not translate the label of
// a member without a wrapper) or B→C (restore it, with a fallback-report row). These tests pin
// what both must give and no text of either: the English program and its Mode C compile and print
// the same; B→C→B and B→A are byte-exact; English that B→C wrote has its report row
// (`T0204.expectEnglishLabelsAreReported`). The members used here have no wrapper and no lexicon
// word for their base name today; `control_thePremise` fails loudly if that changes.
//
// Measured on `a387fab4` (evidence/W09/0204-red-run.log): the tests under "the defect" fail, the
// controls pass.

import Foundation
import Testing

struct T0204Case: Sendable, CustomTestStringConvertible {
    var program: T0193Program
    /// The English labels of the members without a wrapper that the program names.
    var labels: [String]
    var testDescription: String { program.name }
}

enum T0204Programs {
    /// The defect: Mode C does not compile today.
    static let failing: [T0204Case] = [
        // The program of the review (F1), with something printed for the framework member.
        T0204Case(
            program: T0193Program(
                name: "review-f1-compound-names",
                files: [
                    "main": #"""
                    import Foundation
                    func shape<A, B, R>(_ f: (A, B) -> R) -> String { "\(A.self) \(B.self) \(R.self)" }
                    let xs = [3, 1, 2]
                    let dropper = xs.drop(while:)
                    print(Array(try dropper { $0 > 2 }))
                    let urls = FileManager.default.urls(for:in:)
                    print(shape(urls))

                    """#
                ], prints: "[1, 2]\nNSSearchPathDirectory NSSearchPathDomainMask Array<URL>\n"),
            labels: ["while", "for", "in"]),
        // Calls, labels that are keyword-table words: the standard library and a framework; a
        // trailing closure in place of the label; the label on a line of its own.
        T0204Case(
            program: T0193Program(
                name: "calls-keyword-labels",
                files: [
                    "main": #"""
                    import Foundation
                    let xs = [3, 1, 2]
                    print(Array(xs.drop(while: { $0 > 2 })), Array(xs.drop { $0 > 1 }))
                    let rest = xs.drop(
                        while: { $0 != 1 }
                    )
                    print(Array(rest))
                    let bytes = Data([1, 2, 3, 4])
                    print(Array(bytes.subdata(in: 1..<3)))
                    for x in xs where x > 1 { print(Array(xs.drop(while: { $0 >= x })).count) }

                    """#
                ], prints: "[1, 2] [1, 2]\n[1, 2]\n[2, 3]\n2\n2\n"),
            labels: ["while", "in"]),
        // Compound names of the same members, applied at once and kept.
        T0204Case(
            program: T0193Program(
                name: "compound-names-keyword-labels",
                files: [
                    "main": #"""
                    import Foundation
                    let xs = [3, 1, 2]
                    let bytes = Data([1, 2, 3, 4])
                    let cut = bytes.subdata(in:)
                    print(Array(cut(0..<2)), Array(bytes.subdata(in:)(2..<4)))
                    print(Array(try xs.drop(while:)({ $0 > 2 })))
                    let all = [xs.drop(while:), [7, 8].drop(while:)]
                    print(try all.map { Array(try $0 { $0 != 8 && $0 != 1 }) })

                    """#
                ], prints: "[1, 2] [3, 4]\n[1, 2]\n[[1, 2], [8]]\n"),
            labels: ["while", "in"]),
        // Labels that are ordinary lexicon words: calls and compound names, the standard library
        // (`suffix(from:)`, `advanced(by:)`, `partition(by:)`) and a framework
        // (`folding(options:locale:)`).
        T0204Case(
            program: T0193Program(
                name: "ordinary-labels",
                files: [
                    "main": #"""
                    import Foundation
                    let xs = [3, 1, 2]
                    let n = 3
                    print(Array(xs.suffix(from: 1)), Array(xs.suffix(from:)(2)), n.advanced(by: 2), n.advanced(by:)(4))
                    var ys = xs
                    print(ys.partition(by: { $0 > 1 }), ys.count)
                    let fold = "Ab".folding(options:locale:)
                    print(fold(.caseInsensitive, nil), "Cd".folding(options: .caseInsensitive, locale: nil))

                    """#
                ], prints: "[1, 2] [2] 5 7\n1 3\nab cd\n"),
            labels: ["from", "by", "options", "locale"]),
        // A member that has a wrapper beside one that has not, with the same label word:
        // `sorted(by:)` and `first(where:)` are wrapped, `partition(by:)` and `drop(while:)` are
        // not. A repair keyed on the label's word alone breaks one of each pair.
        T0204Case(
            program: T0193Program(
                name: "wrapped-beside-unwrapped",
                files: [
                    "main": #"""
                    let xs = [3, 1, 2]
                    var ys = xs
                    print(xs.sorted(by: >), ys.partition(by: { $0 > 1 }), xs.sorted(by:)(<))
                    print(xs.first(where: { $0 < 3 }) ?? 0, Array(xs.drop(while: { $0 > 2 })), xs.contains(where: { $0 > 2 }))
                    print(xs.first(where:)({ $0 < 2 }) ?? 0, Array(try xs.drop(while:)({ $0 > 1 })))

                    """#
                ], prints: "[3, 2, 1] 1 [1, 2, 3]\n1 [1, 2] true\n1 [1, 2]\n"),
            labels: ["while", "by"]),
        // The member named in one file, its value used in another.
        T0204Case(
            program: T0193Program(
                name: "two-files",
                files: [
                    "Tools": #"""
                    import Foundation
                    func tail(_ xs: [Int]) -> [Int] { Array(xs.drop(while: { $0 > 2 })) }
                    let cut = Data([1, 2, 3, 4]).subdata(in:)

                    """#,
                    "main": #"""
                    import Foundation
                    print(tail([3, 1, 2]), Array(cut(1..<2)), Array([5, 6].suffix(from: 1)))

                    """#,
                ], prints: "[1, 2] [2] [6]\n"),
            labels: ["while", "in", "from"]),
        // An own member with the base name of the library's and other labels, beside the
        // library's member.
        T0204Case(
            program: T0193Program(
                name: "own-member-with-other-labels",
                files: [
                    "main": #"""
                    struct Bag {
                        var items = [3, 1, 2]
                        func drop(first count: Int) -> [Int] { items.filter { $0 <= count } }
                    }
                    let bag = Bag()
                    print(bag.drop(first: 1), bag.drop(first:)(2), Array(bag.items.drop(while: { $0 > 2 })))

                    """#
                ], prints: "[1] [1, 2] [1, 2]\n"),
            labels: ["while"]),
    ]

    /// Right today: members that have a wrapper, with the label words of the failing programs.
    static let wrapped = T0193Program(
        name: "control-wrapped-members",
        files: [
            "main": #"""
            let xs = [3, 1, 2]
            print(xs.sorted(by: >), xs.sorted(by:)(<), xs.first(where: { $0 < 3 }) ?? 0, xs.first(where:)({ $0 < 2 }) ?? 0)
            print(xs.contains(where: { $0 > 2 }), xs.firstIndex(where: { $0 == 1 }) ?? -1, xs.firstIndex(of: 2) ?? -1)

            """#
        ], prints: "[3, 2, 1] [1, 2, 3] 1 1\ntrue 1 2\n")

    /// Right today: own declarations with the names and labels of the library's unwrapped
    /// members, and no library member of those names.
    static let own: [T0193Program] = [
        T0193Program(
            name: "control-own-one-file",
            files: [
                "main": #"""
                struct Bag {
                    var items = [3, 1, 2]
                    func drop(while test: (Int) -> Bool) -> [Int] { items.filter { !test($0) } }
                    func urls(for a: Int, in b: Int) -> Int { a + b }
                    static func subdata(in range: Range<Int>) -> Int { range.count }
                    func suffix(from start: Int) -> Int { start + 1 }
                }
                let bag = Bag()
                print(bag.drop(while: { $0 > 1 }), bag.drop(while:)({ $0 > 2 }), bag.urls(for: 2, in: 3), bag.urls(for:in:)(1, 2))
                print(Bag.subdata(in: 0..<2), Bag.subdata(in:)(0..<3), bag.suffix(from: 1), bag.suffix(from:)(2))

                """#
            ], prints: "[1] [1, 2] 5 3\n2 3 2 3\n"),
        T0193Program(
            name: "control-own-two-files",
            files: [
                "Bag": #"""
                struct Bag {
                    var items = [3, 1, 2]
                    func drop(while test: (Int) -> Bool) -> [Int] { items.filter { !test($0) } }
                    func urls(for a: Int, in b: Int) -> Int { a + b }
                }
                func suffix(from start: Int) -> Int { start + 1 }

                """#,
                "main": #"""
                let bag = Bag()
                print(bag.drop(while: { $0 > 1 }), bag.drop(while:)({ $0 > 2 }), bag.urls(for: 2, in: 3), bag.urls(for:in:)(1, 2))
                print(suffix(from: 1), suffix(from:)(2))

                """#,
            ], prints: "[1] [1, 2] 5 3\n2 3\n"),
    ]

    /// The English labels of the own declarations above.
    static let ownLabels = ["while", "for", "in", "from"]
}

@Suite(.serialized) struct T0204_1_LabelsOfUnwrappedMembers {

    // MARK: the defect (fails today)

    /// The English program and Mode C compile and print the same; B→C→B and B→A are exact;
    /// English that B→C wrote for the labels is reported.
    @Test(arguments: T0204Programs.failing) func modeCCompilesAndMeansTheSame(_ test: T0204Case) throws {
        try T0204.expectAll(test.program, labels: test.labels)
    }

    /// Without the facts (`--no-target-facts`) the rule does not apply at all (the ruling on
    /// review finding F1, tentative D-0161; task 0211): the tool cannot know the members the
    /// other files of the target declare. No label is restored and none is reported; B→C→B and
    /// B→A stay exact; the English program prints, and its Mode C prints the same or is refused
    /// by the compiler, never something else. (Before the ruling this test,
    /// `withoutTargetFactsToo`, required the labels to be restored under the opt-out too.)
    @Test func withoutTargetFactsTheRuleDoesNotApply() throws {
        let test = T0204Programs.failing[1]
        let converted = try #require(try T0193.converted(test.program, [T0145.optOut]))
        let restored = converted.rows.filter { $0.fallbackClass == "untranslated" && test.labels.contains($0.english) }
        #expect(restored.isEmpty, "\(restored)")
        for (_, lines) in converted.code {
            for line in lines {
                for label in test.labels { #expect(try T0204.count(label, in: line) == 0, "\(label): \(line)") }
            }
        }
        try T0204.expectRoundTrips(test.program, [T0145.optOut])
        let got = try T0193.outcomes(test.program, [T0145.optOut])
        #expect(got.english == .printed(test.program.prints), "\(got.english)")
        var refused = false
        if case .refused(let step, _) = got.modeC { refused = step == "swiftc" }
        #expect(got.modeC == .printed(test.program.prints) || refused, "\(got.modeC)")
    }

    /// The same through the build plugin's two steps (`target-facts`, then `--target-facts`).
    @Test func throughTheTwoStepsToo() throws {
        let test = T0204Programs.failing[5]
        let facts = try #require(try T0204.facts(test.program))
        defer { facts.remove() }
        try T0204.expectAll(test.program, labels: test.labels, facts.option)
    }

    /// The wrapped member beside the unwrapped one keeps its Yiddish form: Mode C does not write
    /// `sorted`, `first`, `contains` or the label `where:`, and reports none of them; and the
    /// program means the same (which fails today, for the unwrapped members).
    @Test func theWrappedMemberBesideItKeepsItsYiddishForm() throws {
        let test = T0204Programs.failing[4]
        try T0193.expectSameMeaning(test.program)
        try Self.expectWrappedStayYiddish(test.program)
    }

    // MARK: controls (pass today and must keep passing)

    /// What these tests stand on: the members have no wrapper, so their base names are English in
    /// Mode C today, in calls and in compound names. If this fails, a member got a wrapper or a
    /// lexicon word: the tests above then pin nothing for it and need another member.
    @Test func control_thePremise() throws {
        for (test, members) in [
            (T0204Programs.failing[0], [".drop(", ".urls("]), (T0204Programs.failing[1], [".drop(", ".subdata("]),
            (T0204Programs.failing[2], [".drop(", ".subdata("]),
            (T0204Programs.failing[3], [".suffix(", ".advanced(", ".partition(", ".folding("]),
            (T0204Programs.failing[4], [".drop(", ".partition("]),
        ] {
            let converted = try #require(try T0193.converted(test.program))
            for member in members {
                #expect(T0145.has(converted.code["main"] ?? [], member), "\(test.program.name): `\(member)` is not in Mode C")
            }
        }
    }

    /// Members that have a wrapper mean the same and keep their Yiddish form.
    @Test func control_wrappedMembers() throws {
        try T0204.expectAll(T0204Programs.wrapped, labels: ["by", "where", "of"])
        try Self.expectWrappedStayYiddish(T0204Programs.wrapped)
    }

    /// An own declaration with the name and labels of an unwrapped library member is the
    /// program's: it means the same, and B→A and B→C→B are exact.
    @Test(arguments: T0204Programs.own) func control_ownDeclarationsMeanTheSame(_ program: T0193Program) throws {
        try T0204.expectAll(program, labels: T0204Programs.ownLabels)
    }

    /// It keeps its Yiddish labels: no label of the declarations, of their calls or of their
    /// compound names is English in Mode C, and none is reported.
    @Test(arguments: T0204Programs.own) func control_ownDeclarationsKeepTheirYiddishLabels(_ program: T0193Program) throws {
        let converted = try #require(try T0193.converted(program))
        for (file, lines) in converted.code {
            for (index, line) in lines.enumerated() {
                for label in T0204Programs.ownLabels {
                    #expect(try T0204.count(label, in: line) == 0, "\(program.name)/\(file) line \(index + 1): `\(label):` in \(line)")
                }
            }
        }
        #expect(converted.rows.filter { T0204Programs.ownLabels.contains($0.english) }.isEmpty, "\(converted.rows)")
        // The compound name has the labels of the call and of the declaration.
        let main = converted.code["main"] ?? []
        let declaration = converted.code[program.files.count == 1 ? "main" : "Bag"] ?? []
        let call = try #require(T0204.labels(after: ".urls(", in: main))
        #expect(call.count == 2 && call.allSatisfy { !T0204.hasLatin($0) }, "\(call)")
        let declared = try #require(T0204.labels(after: " urls(", in: declaration))
        #expect(declared.map { $0.split(separator: " ").first.map(String.init) ?? "" } == call, "\(declared) \(call)")
    }

    // MARK: -

    /// Mode C names no wrapped member of these programs in English and reports none.
    static func expectWrappedStayYiddish(
        _ program: T0193Program, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let converted = try #require(try T0193.converted(program, sourceLocation: sourceLocation), sourceLocation: sourceLocation)
        let main = converted.code["main"] ?? []
        for english in [".sorted(", ".first(", ".contains(", ".firstIndex(", "where:", "(of:"] {
            #expect(!T0145.has(main, english), "\(program.name): `\(english)` in Mode C", sourceLocation: sourceLocation)
        }
        let rows = converted.rows.filter { ["sorted", "first", "contains", "firstIndex", "where", "of"].contains($0.english) }
        #expect(rows.isEmpty, "\(program.name): \(rows)", sourceLocation: sourceLocation)
    }
}
