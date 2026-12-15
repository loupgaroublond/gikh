// Task 0210, ruling 3 on the second review (evidence/W09/0206-review.md F3): for the rule "`gikh
// fmt` never joins two names" (D-0158 item 2, D-0159 item 4) the files of ONE call are one
// program. If two spellings that come out alike are two names anywhere in the files of the call
// (both declared, or both spellings the build accepts), no file of the call is rewritten, the call
// exits non-zero and names both places.
//
// The review's case: `one.gikh` declares a recorded variant and its official spelling as two
// names, `main.gikh` prints the variant. The program builds and prints `1`. On the reviewed tree
// `gikh fmt` of both refuses `one.gikh` and rewrites `main.gikh`, and the program then prints `2`.
//
// The pair is read from the compiled spelling table when a test runs (`T0206.digraphRow()`: a
// recorded variant that types a ligature as two letters, and its official spelling); the other
// names are made up.
//
// Measured on 4cdba7ab (evidence/W09/0210-red-run.log): the tests named `control_…` pass, every
// other test fails, the parameterized one in every argument.

import Foundation
import GikhCore
import Testing

@Suite struct T0210_3_FmtOneCallOneProgram {

    static let zeroWidthSpace = "\u{200B}"
    /// Two made-up names that come out alike: an invisible character inside the first.
    static let marked = "אב" + zeroWidthSpace + "גד"
    static let clean = "אבגד"

    struct File: Sendable {
        var path: String
        var text: String
    }

    /// A place the call must name: an occurrence of `name` in the file `path`.
    struct Named: Sendable {
        var path: String
        var name: String
    }

    /// One call of `gikh fmt`: the files on disk, the arguments, and the two names.
    struct Call: Sendable, CustomTestStringConvertible {
        var name: String
        var files: [File]
        var arguments: [String]
        var named: [Named]
        var testDescription: String { name }
    }

    enum Shape: String, Sendable, CaseIterable, CustomTestStringConvertible {
        case directory = "a directory"
        case twoFiles = "two files, the declaring one first"
        case twoFilesOtherOrder = "two files, the declaring one last"
        case threeFiles = "three files, one of them only unformatted"
        case threeFilesOtherOrder = "three files in another order"
        case subdirectory = "a directory with a subdirectory"
        case fileAndDirectory = "a file and a directory"
        case declaredInTwoFiles = "the two accepted spellings declared in two files, used in a third"
        case invisibleDeclaredInTwoFiles = "a name with an invisible character and the name without, declared in two files"
        case acceptedAndOnlyUsed = "the two accepted spellings only used, in two files"
        var testDescription: String { rawValue }
    }

    /// The call of one shape. `variant` and `official` are two spellings the build accepts that
    /// `fmt` writes alike.
    static func call(_ shape: Shape) throws -> Call {
        let row = try T0206.digraphRow()
        let (variant, official) = (row.variant, row.official)
        let letWord = try T0206.letWord()
        let printWord = try T0210.printWord()
        let declaresBoth = "\(letWord) \(variant) = 1\n\(letWord) \(official) = 2\n"
        let usesVariant = "\(printWord)(\(variant))\n"
        // In no file of its own would anything be joined; the file is not in fmt form.
        let unformatted = "\(letWord) הוז = 3\n\(printWord)(הוז)\n"
        func both(_ path: String) -> [Named] { [Named(path: path, name: variant), Named(path: path, name: official)] }
        switch shape {
        case .directory:
            return Call(
                name: shape.rawValue, files: [File(path: "d/one.gikh", text: declaresBoth), File(path: "d/main.gikh", text: usesVariant)],
                arguments: ["d"], named: both("d/one.gikh"))
        case .twoFiles:
            return Call(
                name: shape.rawValue, files: [File(path: "d/one.gikh", text: declaresBoth), File(path: "d/main.gikh", text: usesVariant)],
                arguments: ["d/one.gikh", "d/main.gikh"], named: both("d/one.gikh"))
        case .twoFilesOtherOrder:
            return Call(
                name: shape.rawValue, files: [File(path: "d/one.gikh", text: declaresBoth), File(path: "d/main.gikh", text: usesVariant)],
                arguments: ["d/main.gikh", "d/one.gikh"], named: both("d/one.gikh"))
        case .threeFiles:
            return Call(
                name: shape.rawValue,
                files: [
                    File(path: "d/one.gikh", text: declaresBoth), File(path: "d/main.gikh", text: usesVariant),
                    File(path: "d/other.gikh", text: unformatted),
                ],
                arguments: ["d/one.gikh", "d/main.gikh", "d/other.gikh"], named: both("d/one.gikh"))
        case .threeFilesOtherOrder:
            return Call(
                name: shape.rawValue,
                files: [
                    File(path: "d/one.gikh", text: declaresBoth), File(path: "d/main.gikh", text: usesVariant),
                    File(path: "d/other.gikh", text: unformatted),
                ],
                arguments: ["d/other.gikh", "d/main.gikh", "d/one.gikh"], named: both("d/one.gikh"))
        case .subdirectory:
            return Call(
                name: shape.rawValue,
                files: [File(path: "d/sub/one.gikh", text: declaresBoth), File(path: "d/main.gikh", text: usesVariant)],
                arguments: ["d"], named: both("d/sub/one.gikh"))
        case .fileAndDirectory:
            return Call(
                name: shape.rawValue, files: [File(path: "d/one.gikh", text: declaresBoth), File(path: "e/main.gikh", text: usesVariant)],
                arguments: ["e/main.gikh", "d"], named: both("d/one.gikh"))
        case .declaredInTwoFiles:
            return Call(
                name: shape.rawValue,
                files: [
                    File(path: "d/one.gikh", text: "\(letWord) \(variant) = 1\n"), File(path: "d/two.gikh", text: "\(letWord) \(official) = 2\n"),
                    File(path: "d/other.gikh", text: unformatted),
                ],
                arguments: ["d"], named: [Named(path: "d/one.gikh", name: variant), Named(path: "d/two.gikh", name: official)])
        case .invisibleDeclaredInTwoFiles:
            return Call(
                name: shape.rawValue,
                files: [
                    File(path: "d/one.gikh", text: "\(letWord) \(marked) = 1\n"), File(path: "d/two.gikh", text: "\(letWord) \(clean) = 2\n"),
                ],
                arguments: ["d"], named: [Named(path: "d/one.gikh", name: marked), Named(path: "d/two.gikh", name: clean)])
        case .acceptedAndOnlyUsed:
            return Call(
                name: shape.rawValue,
                files: [
                    File(path: "d/one.gikh", text: "\(printWord)(\(variant))\n"), File(path: "d/two.gikh", text: "\(printWord)(\(official))\n"),
                ],
                arguments: ["d/one.gikh", "d/two.gikh"],
                named: [Named(path: "d/one.gikh", name: variant), Named(path: "d/two.gikh", name: official)])
        }
    }

    /// Writes the files of `call` into a new directory, runs `gikh fmt` with its arguments, and
    /// returns the result with every file's bytes afterwards.
    static func run(_ call: Call) throws -> (result: W08R.ProcessResult, after: [String: [UInt8]]) {
        let work = try T0210.work("call")
        defer { try? FileManager.default.removeItem(at: work) }
        for file in call.files { try T0189.write(file.text, work.appending(path: file.path)) }
        let result = try W08R.gikh(["fmt"] + call.arguments, in: work)
        return (result, try T0210.snapshot(work))
    }

    // MARK: No file of the call is rewritten

    @Test(arguments: Shape.allCases)
    func fmtOfSeveralFilesWritesNoneWhenTwoNamesOfTheCallWouldBeJoined(shape: Shape) throws {
        let call = try Self.call(shape)
        let got = try Self.run(call)
        #expect(got.result.status != 0, "\(call.name): \(got.result)")
        for file in call.files {
            #expect(
                got.after[file.path] == Array(file.text.utf8),
                "\(call.name): \(file.path) was rewritten: \(String(decoding: got.after[file.path] ?? [], as: UTF8.self).debugDescription)")
        }
        #expect(got.after.count == call.files.count, "\(call.name): the files are now \(got.after.keys.sorted())")
        // Both places: a place of each of the two names, by file, line and column.
        let output = got.result.standardError + got.result.standardOutput
        for named in call.named {
            let text = try #require(call.files.first { $0.path == named.path }).text
            #expect(
                T0206.mentionsAPlace(of: named.name, in: text, file: named.path, output: output),
                "\(call.name): no place of \(T0189.values(named.name).map(T0206.hex)) in \(named.path) is named: \(got.result)")
        }
        // Nothing of the files goes to standard output.
        #expect(got.result.standardOutput.isEmpty, "\(call.name): \(got.result)")
    }

    // MARK: Controls (pass on 4cdba7ab)

    /// `gikh fmt` of the text typed in official form (in a directory of its own).
    static func official(_ text: String) throws -> [UInt8] { Array(try T0206.official(text).utf8) }

    /// One file given alone is formatted as before: `gikh fmt` sees no other file, so the file that
    /// only uses the variant is rewritten to the official spelling (D-0035 item 7, D-0159 item 4),
    /// and the file that declares both, not being named, is not touched.
    @Test func control_oneFileGivenAloneIsFormattedAsBefore() throws {
        var call = try Self.call(.twoFiles)
        call.arguments = ["d/main.gikh"]
        let row = try T0206.digraphRow()
        let got = try Self.run(call)
        #expect(got.result.status == 0, "\(got.result)")
        #expect(got.after["d/main.gikh"] == (try Self.official("\(try T0210.printWord())(\(row.official))\n")), "main.gikh is not formatted")
        #expect(got.after["d/one.gikh"] == Array(call.files[0].text.utf8), "one.gikh was touched")
    }

    /// The file that declares both, given alone, is refused as before and left.
    @Test func control_theFileThatDeclaresBothIsRefusedAlone() throws {
        var call = try Self.call(.twoFiles)
        call.arguments = ["d/one.gikh"]
        let got = try Self.run(call)
        #expect(got.result.status != 0, "\(got.result)")
        for file in call.files { #expect(got.after[file.path] == Array(file.text.utf8), "\(file.path) was touched") }
        for named in call.named {
            #expect(
                T0206.mentionsAPlace(of: named.name, in: call.files[0].text, file: named.path, output: got.result.standardError), "\(got.result)")
        }
    }

    /// Several files in which no two names would be joined are all formatted, as before, in one
    /// call: one spelling of the pair in every file; a name typed carelessly in one file (an
    /// invisible character, a last letter not final: a spelling that is only used and that the
    /// build refuses) and declared in official form in another; names that stay different.
    @Test func control_severalFilesWithNothingToJoinAreFormatted() throws {
        let row = try T0206.digraphRow()
        let letWord = try T0206.letWord()
        let printWord = try T0210.printWord()
        // Each file as typed, and the same file typed in official form.
        let sets: [(name: String, files: [(path: String, typed: String, official: String)])] = [
            (
                "only the variant, in two files",
                [
                    ("d/one.gikh", "\(letWord) \(row.variant) = 1\n", "\(letWord) \(row.official) = 1\n"),
                    ("d/main.gikh", "\(printWord)(\(row.variant))\n", "\(printWord)(\(row.official))\n"),
                ]
            ),
            (
                "only the official spelling, in two files",
                [
                    ("d/one.gikh", "\(letWord) \(row.official) = 1\n", "\(letWord) \(row.official) = 1\n"),
                    ("d/main.gikh", "\(printWord)(\(row.official))\n", "\(printWord)(\(row.official))\n"),
                ]
            ),
            (
                "an invisible character in a use, the name declared clean in another file",
                [
                    ("d/one.gikh", "\(letWord) \(Self.clean) = 1\n", "\(letWord) \(Self.clean) = 1\n"),
                    ("d/main.gikh", "\(printWord)(\(Self.marked))\n", "\(printWord)(\(Self.clean))\n"),
                ]
            ),
            (
                "a last letter not final in a use, the name declared in another file",
                [
                    ("d/one.gikh", "\(letWord) בלאן = 1\n", "\(letWord) בלאן = 1\n"),
                    ("d/main.gikh", "\(printWord)(בלאנ)\n", "\(printWord)(בלאן)\n"),
                ]
            ),
            (
                "names that stay different",
                [
                    ("d/one.gikh", "\(letWord) בלאנ = 1\n", "\(letWord) בלאן = 1\n"),
                    ("d/two.gikh", "\(letWord) גלאצ = 2\n", "\(letWord) גלאץ = 2\n"),
                    ("d/main.gikh", "\(printWord)(בלאנ, גלאצ, \(Self.clean))\n", "\(printWord)(בלאן, גלאץ, \(Self.clean))\n"),
                ]
            ),
        ]
        for set in sets {
            for arguments in [["d"], set.files.map(\.path), set.files.map(\.path).reversed()] {
                let call = Call(name: set.name, files: set.files.map { File(path: $0.path, text: $0.typed) }, arguments: arguments, named: [])
                let got = try Self.run(call)
                #expect(got.result.status == 0, "\(set.name), \(arguments): \(got.result)")
                for file in set.files {
                    #expect(got.after[file.path] == (try Self.official(file.official)), "\(set.name), \(arguments): \(file.path) is not formatted")
                }
            }
        }
    }

    /// `text` in `gikh fmt` form but for the spelling `variant`, which stays as typed (the build
    /// takes a recorded variant as a name of its own): `fmt` of the text with a made-up word in its
    /// place, and the variant put back.
    static func inFmtForm(_ text: String, variant: String) throws -> String {
        let placeholder = "חטי"
        try #require(!T0189.contains(text, placeholder))
        return T0206.replacing(placeholder, with: variant, in: try T0206.official(T0206.replacing(variant, with: placeholder, in: text)))
    }

    /// The pair is two spellings the build accepts, and the review's program is a program: the two
    /// files build and print `1` (the variant's value); one file that declares and prints both
    /// prints `1 2`; and `fmt` writes each spelling alone as the official one.
    @Test func control_thePairIsTwoNamesTheBuildAccepts() throws {
        let row = try T0206.digraphRow()
        let work = try T0210.work("pair")
        defer { try? FileManager.default.removeItem(at: work) }
        let call = try Self.call(.twoFiles)
        for file in call.files { try T0189.write(try Self.inFmtForm(file.text, variant: row.variant), work.appending(path: file.path)) }
        let printed = try #require(try T0189.gikhPrints("d", name: "two-files", in: work, "the review's program"))
        expectScalars(printed, "1\n", "the review's program prints")
        try T0189.write(
            try Self.inFmtForm(call.files[0].text + "\(try T0210.printWord())(\(row.variant), \(row.official))\n", variant: row.variant),
            work.appending(path: "e/main.gikh"))
        let both = try #require(try T0189.gikhPrints("e", name: "one-file", in: work, "both names in one file"))
        expectScalars(both, "1 2\n", "both names in one file print")
        for typed in [row.variant, row.official] {
            let formatted = try T0210.fmt(name: typed)
            #expect(formatted.result.status == 0, "\(formatted.result)")
            expectScalars(formatted.name, row.official, "fmt of the spelling alone")
        }
        try T0189.requireFree(Self.clean)
        try T0189.requireFree("הוז")
        try T0189.requireFree("חטי")
    }
}
