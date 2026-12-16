// Task 0211: what the review of the 0204 fix found untested (evidence/W09/0204-review.md,
// "Mutation" and "must change" item 4; docs/b-to-c.md §4.18 and §4.9 item 3). Each test passes on
// `mswssuok` and fails under one of the review's surviving mutations
// (evidence/W09/0211-mutation-run.md has the table):
//
//  * the report row of a restored label: class `untranslated`, one row per label, at the label
//    (R10);
//  * each stand-back condition of §4.18: a type of the file after a dot (R2), a payload case of
//    the file (R3, R25), the labels of a compound name (R5), an `own-case` of another file (R7),
//    an `own-case` that a function explains (R8), a parameter left out (R14), several unlabelled
//    arguments for one parameter (R21);
//  * a trailing closure counted as an argument (R13), the labels of further trailing closures
//    (R20);
//  * a label without a certain reading stays as written (R19);
//  * §4.9 item 3 for `self.init(…)`, `Self.init(…)` and `T<…>.init(…)` (R16).
//
// Programs are English text, converted at test time; helpers in T0193Support, T0204Support and
// T0211Support. The own names (`zzk`, `zzq`, …) have no lexicon word, as the library's unwrapped
// members have none: `control_thePremise` says so.

import Foundation
import Testing

struct T0211Case: Sendable, CustomTestStringConvertible {
    var program: T0193Program
    /// The labels the rule restores in `main`, as "line English", in the report's order.
    var restored: [String]
    var testDescription: String { program.name }
}

enum T0211Programs {
    static let standBack: [T0211Case] = [
        // R2: a nested type of the file, called through its outer type.
        T0211Case(
            program: T0193Program(
                name: "a-type-of-the-file-after-a-dot",
                files: [
                    "main": #"""
                    struct Outer {
                        struct Zzn {
                            var size: Int
                            init(for size: Int) { self.size = size }
                        }
                    }
                    print(Outer.Zzn(for: 2).size, Array([3, 1, 2].drop(while: { $0 > 2 })))

                    """#
                ], prints: "2 [1, 2]\n"),
            restored: ["7 while"]),
        // R3, R25: a payload case of the file; a function of the same name with other labels in
        // another file, so that only the file's own reading explains the call.
        T0211Case(
            program: T0193Program(
                name: "a-payload-case-of-the-file",
                files: [
                    "Other": "struct Other { func zzk(with n: Int) -> Int { n + 1 } }\n",
                    "main": #"""
                    enum Kind { case zzk(for: Int, name: String = "x") }
                    let kind = Kind.zzk(for: 12)
                    if case .zzk(for: let n, name: _) = kind { print(n, Other().zzk(with: 1)) }

                    """#,
                ], prints: "12 2\n"),
            restored: []),
        // R5: an own member with other labels beside the library's member named by a compound
        // name, in the file and in another file.
        T0211Case(
            program: T0193Program(
                name: "a-compound-name-beside-an-own-member-of-the-name",
                files: [
                    "Bag": "struct Bag { func suffix(after n: Int) -> Int { n + 1 } }\n",
                    "main": #"""
                    struct Box { func drop(first n: Int) -> Int { n } }
                    let xs = [3, 1, 2]
                    print(Array(try xs.drop(while:)({ $0 > 2 })), Array(xs.suffix(from:)(2)))
                    print(Box().drop(first:)(4), Bag().suffix(after:)(5), Box().drop(first: 6), Bag().suffix(after: 7))

                    """#,
                ], prints: "[1, 2] [2]\n4 6 6 8\n"),
            restored: ["3 while", "3 from"]),
        // R7: an enum case with a payload in another file, no function of the name anywhere.
        T0211Case(
            program: T0193Program(
                name: "an-own-case-of-another-file",
                files: [
                    "Decls": "enum Kind { case zzk(for: Int), zzj(from: Int, to: Int) }\n",
                    "main": #"""
                    let kind = Kind.zzk(for: 12)
                    let make = Kind.zzj(from:to:)
                    if case .zzk(for: let n) = kind, case .zzj(from: let a, to: let b) = make(1, 2) { print(n, a, b) }

                    """#,
                ], prints: "12 1 2\n"),
            restored: []),
        // R8: a static function of another file is in the facts as an `own-case` AND as an
        // `own-member` with its labels: the function explains the entry, so the library's member
        // of that name with other labels is still restored.
        T0211Case(
            program: T0193Program(
                name: "an-own-static-function-beside-the-librarys-member",
                files: [
                    "Bag": "struct Bag { static func drop(first n: Int) -> Int { n } }\n",
                    "main": #"""
                    print(Bag.drop(first: 4), Array([3, 1, 2].drop(while: { $0 > 2 })))

                    """#,
                ], prints: "4 [1, 2]\n"),
            restored: ["1 while"]),
        // R14: parameters with defaults left out, in the middle and at the end.
        T0211Case(
            program: T0193Program(
                name: "parameters-left-out",
                files: [
                    "Bag": #"""
                    struct Bag {
                        func zzr(from a: Int, to b: Int = 10, using c: Int = 100, by d: Int = 1000) -> Int { a + b + c + d }
                    }

                    """#,
                    "main": #"""
                    let bag = Bag()
                    print(bag.zzr(from: 1, using: 2), bag.zzr(from: 1, by: 2), bag.zzr(from: 1, to: 2, by: 3), bag.zzr(from: 1))

                    """#,
                ], prints: "1013 113 106 1111\n"),
            restored: []),
        // R21: several unlabelled arguments for one parameter, before a label.
        T0211Case(
            program: T0193Program(
                name: "an-unlabelled-variadic-before-a-label",
                files: [
                    "Bag": "struct Bag { func zzv(_ items: Int..., by step: Int) -> Int { items.count * step } }\n",
                    "main": #"""
                    print(Bag().zzv(1, 2, 3, by: 4), Bag().zzv(5, by: 6), Bag().zzv(by: 7))

                    """#,
                ], prints: "12 6 0\n"),
            restored: []),
    ]

    /// The row: several restored labels on one line, twice the same label, a label that is a
    /// keyword-table word and labels that are not, a compound name, an indented line.
    static let rows = T0193Program(
        name: "rows",
        files: [
            "main": #"""
            import Foundation
            let xs = [3, 1, 2]
            print(Array(xs.drop(while: { $0 > 2 })), Array(xs.suffix(from: 1)), Array(xs.suffix(from:)(2)))
            func cut() -> Data {
                Data([1, 2, 3]).subdata(in: 1..<3)
            }
            print(Array(cut()), "Ab".folding(options: .caseInsensitive, locale: nil))

            """#
        ], prints: "[1, 2] [1, 2] [2]\n[2, 3] ab\n")

    /// §4.9 item 3 for the forms the review names.
    static let initForms = T0193Program(
        name: "init-forms",
        files: [
            "Model": #"""
            struct Item: Identifiable {
                var id: Int
                var name: String
                static func build() -> Item { Self.init(id: 7, name: "g") }
                static func make() -> (Int, String) -> Item { Self.init(id:name:) }
            }
            struct Box<Value>: Identifiable { var id: Int; var value: Value }

            """#,
            "main": #"""
            extension Item {
                init(name: String) { self.init(id: 1, name: name) }
            }
            print(Item(name: "a").id, Item.build().name, Item.make()(2, "b").name)
            print(Box<String>.init(id: 3, value: "c").value, Box<Int>.init(id:value:)(4, 5).id)

            """#,
        ], prints: "1 g b\nc 4\n")
}

@Suite(.serialized) struct T0211_2_StandBackConditions {

    // MARK: the stand-back conditions (R2, R3, R5, R7, R8, R14, R21, R25)

    /// The English program and Mode C compile and print the same, and B→C→B and B→A are exact.
    @Test(arguments: T0211Programs.standBack) func modeCCompilesAndMeansTheSame(_ test: T0211Case) throws {
        try T0193.expectSameMeaning(test.program)
        try T0204.expectRoundTrips(test.program)
    }

    /// Exactly the library's labels are restored and reported, none of the program's own.
    @Test(arguments: T0211Programs.standBack) func onlyTheLibrarysLabelsAreRestored(_ test: T0211Case) throws {
        let converted = try #require(try T0211.converted(test.program))
        #expect(T0211.restored(converted) == test.restored, "\(test.program.name): \(converted.restored)")
        #expect(converted.restored.allSatisfy { $0.file == "main" }, "\(converted.restored)")
    }

    // MARK: the row (R10)

    /// Each restored label has one row of class `untranslated`, in the order of the text, whose
    /// column is where the Mode B label stands and whose Yiddish is that label; nothing else of
    /// the program has that class.
    @Test func aRestoredLabelHasOneRowOfClassUntranslatedAtTheLabel() throws {
        let program = T0211Programs.rows
        try T0193.expectSameMeaning(program)
        let converted = try #require(try T0211.converted(program))
        #expect(
            T0211.restored(converted) == ["3 while", "3 from", "3 from", "5 in", "7 options", "7 locale"],
            "\(converted.restored)")
        for row in converted.restored {
            #expect(T0211.isAtItsLabel(row, in: converted), "\(row): the Mode B line has not the row's Yiddish at the column")
            #expect(!T0204.hasLatin(row.yiddish), "\(row)")
        }
        // The two `from` of line 3 are two places.
        let columns = converted.restored.filter { $0.line == 3 }.map(\.column)
        #expect(columns == columns.sorted() && Set(columns).count == 3, "\(columns)")
        // The labels are the only rows of the class, and the labels have no row of another class.
        let labels = ["while", "from", "in", "options", "locale"]
        #expect(converted.rows.filter { labels.contains($0.english) && $0.fallbackClass != "untranslated" }.isEmpty, "\(converted.rows)")
    }

    // MARK: the labels the rule reads in a call (R13, R20)

    /// The rule reads the text: these two programs name members that nothing declares with those
    /// arguments, so they are converted and not compiled (no member of the library that stands in
    /// English in Mode B takes a label AND a trailing closure, measured for this test).
    ///
    /// A trailing closure is an argument: `zzm(from: 1) { … }` cannot be the own `zzm(from:)` of
    /// the other file, which takes one argument, so its label is restored; `zzm(from: 2)` can,
    /// and keeps its label.
    @Test func aTrailingClosureIsAnArgumentOfTheCall() throws {
        let program = T0193Program(
            name: "trailing-closure-counts",
            files: [
                "Bag": "struct Bag { func zzm(from n: Int) -> Int { n } }\n",
                "main": #"""
                let xs = [3, 1, 2]
                print(xs.zzm(from: 1) { 2 })
                print(Bag().zzm(from: 2))

                """#,
            ], prints: "")
        let converted = try #require(try T0211.converted(program))
        #expect(T0211.restored(converted) == ["2 from"], "\(converted.restored)")
    }

    /// The labels of further trailing closures are labels of the call: each is restored, with
    /// its row at the label.
    @Test func theLabelsOfFurtherTrailingClosuresAreRestored() throws {
        let program = T0193Program(
            name: "further-trailing-closures",
            files: [
                "main": #"""
                let xs = [3, 1, 2]
                print(xs.zzm(from: 1) { 1 } to: { 2 } by: { 3 })

                """#
            ], prints: "")
        let converted = try #require(try T0211.converted(program))
        #expect(T0211.restored(converted) == ["2 from", "2 to", "2 by"], "\(converted.restored)")
        for row in converted.restored { #expect(T0211.isAtItsLabel(row, in: converted), "\(row)") }
        for label in ["from", "to", "by"] {
            #expect(try T0204.count(label, in: converted.code["main"]?[1] ?? "") == 1, "\(label)")
        }
    }

    // MARK: a label without a certain reading (R19)

    /// A label of two words whose second is no word of any dictionary (made here from the Mode B
    /// label by writing each scalar after the maqaf three times, so nothing Yiddish is written in
    /// this file) has no certain reading: the whole label stays as written, without a row, and
    /// is not written half in English. The certain label on the next line is still restored.
    /// The member of line 2 is declared nowhere: the program is converted, not compiled.
    @Test func aLabelWithoutACertainReadingStaysAsWritten() throws {
        let program = T0193Program(
            name: "uncertain-label",
            files: [
                "main": #"""
                let xs = [3, 1, 2]
                let a = xs.zzm(fromIndex: 1)
                let b = xs.suffix(from: 2)

                """#
            ], prints: "")
        let work = try W08R.temporaryDirectory("t0211")
        defer { try? FileManager.default.removeItem(at: work) }
        let first = try #require(try T0211.convert(program, in: work))
        let row = try #require(first.restored.first { $0.line == 2 })
        // Mode B again with the label of line 2 replaced.
        let url = work.appending(path: "b/main.gikh")
        var lines = try T0204.lines(url)
        var scalars = Array(lines[1].unicodeScalars)
        let word = Array(row.yiddish.unicodeScalars)
        let maqaf = try #require(word.lastIndex(of: "\u{05BE}"), "the label has not two words: \(row)")
        let doubled = Array(word[...maqaf]) + word[(maqaf + 1)...].flatMap { [$0, $0, $0] }
        scalars.replaceSubrange((row.column - 1)..<(row.column - 1 + word.count), with: doubled)
        lines[1] = String(String.UnicodeScalarView(scalars))
        try Data(lines.joined(separator: "\n").utf8).write(to: url)
        let gikh = try W08R.gikhExecutable()
        let again = try W08R.run(gikh, ["to-hybrid", "b", "-o", "c2", "--fallback-report", "report2.tsv"], in: work)
        try #require(again.status == 0, "\(again)")
        let rows = try T0211.rows(work.appending(path: "report2.tsv")).filter { $0.fallbackClass == "untranslated" }
        #expect(rows.map { "\($0.line) \($0.english)" } == ["3 from"], "\(rows)")
        let code = try T0145.code(work.appending(path: "c2/main.swift"))
        #expect(try !T0204.hasLatin(String(code[1].drop { $0 != "(" }.prefix { $0 != ":" })) && T0204.count("from", in: code[2]) == 1, "\(code)")
        let kept = String(String.UnicodeScalarView(doubled))
        #expect(
            Array(code[1].unicodeScalars).split(separator: "(").contains { $0.starts(with: Array((kept + ":").unicodeScalars)) },
            "the label of line 2 is not as written: \(code[1])")
    }

    // MARK: §4.9 item 3 (R16)

    /// `self.init(id: …)` in an extension's `init`, `Self.init(id: …)` and `Self.init(id:name:)`
    /// inside the type, `Box<String>.init(id: …)` and `Box<Int>.init(id:value:)`: Mode C compiles
    /// and means the same, each `id` label is English with a row of class `requirement`, and the
    /// label rule of §4.18 reports nothing.
    @Test func theInitFormsOfAMemberwiseType() throws {
        let program = T0211Programs.initForms
        try T0193.expectSameMeaning(program)
        try T0204.expectRoundTrips(program)
        let converted = try #require(try T0211.converted(program))
        #expect(converted.restored.isEmpty, "\(converted.restored)")
        let rows = converted.rows.filter { $0.english == "id" }
        #expect(rows.allSatisfy { $0.fallbackClass == "requirement" }, "\(rows)")
        // Model: the declaration (2), `Self.init(id: …)` (4), `Self.init(id:name:)` (5), the
        // declaration of Box (7). main: `self.init(id: …)` (2), the two forms of Box (5).
        #expect(rows.filter { $0.file == "Model" }.map(\.line) == [2, 4, 5, 7], "\(rows)")
        #expect(rows.filter { $0.file == "main" }.map(\.line) == [2, 5, 5], "\(rows)")
        for row in rows { #expect(T0211.isAtItsLabel(row, in: converted), "\(row)") }
    }

    // MARK: control

    /// What these tests stand on: the own names used here have no lexicon word (they are English
    /// in Mode C), like the library's unwrapped members.
    @Test func control_thePremise() throws {
        let converted = try #require(try T0211.converted(T0211Programs.standBack[5].program))
        #expect(T0145.has(converted.code["main"] ?? [], ".zzr("))
        let rows = try #require(try T0211.converted(T0211Programs.rows))
        for member in [".drop(", ".suffix(", ".subdata(", ".folding("] { #expect(T0145.has(rows.code["main"] ?? [], member), "\(member)") }
    }
}
