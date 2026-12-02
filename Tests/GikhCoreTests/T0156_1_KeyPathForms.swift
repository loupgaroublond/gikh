// Task 0156: inside a key-path literal a member of a library type is written with its original
// (English) name in Mode C, because a key-path component cannot be inlined: the Yiddish name
// designates the wrapper's computed property, another key path than the original's. Report, rules
// and numbered choices: evidence/W09/0156-tests-report.md.
//
// Everything here goes through the `gikh` executable of this build with the compiled dictionaries.
// Fixtures (Tests/Fixtures/T0156): `forms/` and `shadow/` are two targets; `english/` is the
// program, `gikh/` is `gikh to-yiddish english` (words the lexicon lacks stay English, which does
// not matter here), `mode-c/` the expected Mode C without its first line, `key-path-rows.tsv` the
// expected rows of class `key-path` of the fallback report without the directory and the task,
// `expected.txt` what the English program prints. `support/Probe.swift` is compiled beside both.
//
// The rule the goldens pin (W = the Yiddish name of a property component):
//  R1 the root is known from the text (written as a library type the target does not declare, or
//     the literal is the first argument of a `key-path-roots:` entry of dictionary 5) and
//     dictionary 2 has the `var` W in exactly that type: the first component is written in English,
//     also when the target declares W elsewhere (`@״סביבה(\.dismiss) private var אַוועקשיקן`);
//  R2 otherwise, W is written in English when no file of the target declares W and every
//     dictionary-2 `var` named W has the same English name; else it stays Yiddish (the wrapper).
//  C→B restores each from its `fallback` source-map entry; the report's class is `key-path`.

import Foundation
import Testing

enum T0156 {
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/T0156")
        .standardizedFileURL

    struct Work {
        var root: URL
        var fixtures: URL { root.appending(path: "f") }
        func remove() { try? FileManager.default.removeItem(at: root) }
        func text(_ relative: String) throws -> String {
            String(decoding: try Data(contentsOf: root.appending(path: relative)), as: UTF8.self)
        }
    }

    /// A new temporary directory holding a copy of Tests/Fixtures/T0156 as `f`.
    static func work() throws -> Work {
        let work = Work(root: try W08R.temporaryDirectory("t0156"))
        try FileManager.default.copyItem(at: fixturesDirectory, to: work.fixtures)
        return work
    }

    @discardableResult
    static func gikh(
        _ arguments: [String], in work: Work, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> W08R.ProcessResult {
        let result = try W08R.run(try W08R.gikhExecutable(), arguments, in: work.root)
        #expect(result.status == 0, "gikh \(arguments.joined(separator: " ")): \(result)", sourceLocation: sourceLocation)
        return result
    }

    static func lines(_ text: String) -> [String] {
        var result = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        if result.last == "" { result.removeLast() }
        return result
    }

    /// Expects the Mode C file to be the golden after its `#sourceLocation` line, byte for byte.
    static func expectGolden(
        _ modeC: String, _ golden: String, in work: Work, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let got = Array(lines(try work.text(modeC)).dropFirst())
        let want = lines(try work.text(golden))
        #expect(got.count == want.count, "\(modeC): \(got.count) lines, expected \(want.count)", sourceLocation: sourceLocation)
        for (index, pair) in zip(got, want).enumerated() where Array(pair.0.utf8) != Array(pair.1.utf8) {
            Issue.record("\(modeC) line \(index + 2): \(pair.0)\nexpected: \(pair.1)", sourceLocation: sourceLocation)
        }
    }

    /// The rows of class `key-path` of a fallback report as `file⟶line⟶column⟶class⟶english⟶yiddish`
    /// (the file's last path component), and the set of their tasks.
    static func keyPathRows(_ report: String) -> (rows: [String], tasks: Set<String>) {
        var rows: [String] = []
        var tasks = Set<String>()
        for line in lines(report) {
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard fields.count == 7, fields[3] == "key-path" else { continue }
            let file = fields[0].split(separator: "/").last.map(String.init) ?? ""
            rows.append([file, fields[1], fields[2], fields[3], fields[5], fields[6]].joined(separator: "\t"))
            tasks.insert(fields[4])
        }
        return (rows, tasks)
    }

    /// `gikh to-hybrid <gikh dir> -o <name>`, then the program built as `gikh compile` builds
    /// (the implicit imports file, ביבליאָטעק beside `gikh`) with support/Probe.swift; its output.
    static func modeCOutput(_ gikhDirectory: String, name: String, in work: Work) throws -> String {
        try gikh(["to-hybrid", gikhDirectory, "-o", name], in: work)
        try gikh(["implicit-imports", "\(name)/_GikhImplicitImports.swift"], in: work)
        let products = try W08R.gikhExecutable().deletingLastPathComponent().path
        let sources = ["Model.swift", "main.swift", "_GikhImplicitImports.swift"].map { work.root.appending(path: "\(name)/\($0)").path }
        return try build(sources, extra: ["-I", products, "-L", products, "-lביבליאָטעק"], name: "\(name)-program", in: work)
    }

    static func build(_ sources: [String], extra: [String], name: String, in work: Work) throws -> String {
        let executable = work.root.appending(path: name)
        let built = try W08R.run(
            URL(filePath: "/usr/bin/xcrun"),
            ["swiftc", "-swift-version", "6"] + sources + [work.fixtures.appending(path: "support/Probe.swift").path] + extra
                + ["-o", executable.path], in: work.root)
        #expect(built.status == 0, "swiftc for \(name): \(built)")
        #expect(!built.standardError.contains("warning:"), "swiftc for \(name) warns: \(built)")
        guard built.status == 0 else { return "" }
        let ran = try W08R.run(executable, [], in: work.root)
        #expect(ran.status == 0)
        return ran.standardOutput
    }

    /// A target made of the English `files` (name → text), converted with `gikh to-yiddish` into
    /// `<name>-b` and with `gikh to-hybrid` into `<name>-c`; the Mode C code lines of each file.
    static func convert(_ files: [String: String], name: String, in work: Work) throws -> [String: [String]] {
        let english = work.root.appending(path: "\(name)-a")
        try FileManager.default.createDirectory(at: english, withIntermediateDirectories: true)
        for (file, text) in files { try Data(text.utf8).write(to: english.appending(path: "\(file).swift")) }
        try gikh(["to-yiddish", "\(name)-a", "-o", "\(name)-b"], in: work)
        try gikh(["to-hybrid", "\(name)-b", "-o", "\(name)-c"], in: work)
        try gikh(["to-yiddish"] + files.keys.sorted().map { "\(name)-c/\($0).swift" } + ["-o", "\(name)-back"], in: work)
        var result: [String: [String]] = [:]
        for file in files.keys {
            result[file] = Array(lines(try work.text("\(name)-c/\(file).swift")).dropFirst())
            #expect(
                try Data(contentsOf: work.root.appending(path: "\(name)-back/\(file).gikh"))
                    == Data(contentsOf: work.root.appending(path: "\(name)-b/\(file).gikh")), "\(name)/\(file): B→C→B")
        }
        return result
    }
}

@Suite struct T0156_1_KeyPathForms {

    static let targets = ["forms", "shadow"]

    // MARK: the new behaviour

    @Test(arguments: targets) func modeCIsTheGolden(_ target: String) throws {
        let work = try T0156.work()
        defer { work.remove() }
        try T0156.gikh(["to-hybrid", "f/\(target)/gikh", "-o", "c"], in: work)
        for file in ["main", "Model"] {
            try T0156.expectGolden("c/\(file).swift", "f/\(target)/mode-c/\(file).swift.txt", in: work)
        }
    }

    @Test(arguments: targets) func everyComponentWrittenInEnglishIsInTheFallbackReport(_ target: String) throws {
        let work = try T0156.work()
        defer { work.remove() }
        try T0156.gikh(["to-hybrid", "f/\(target)/gikh", "-o", "c", "--fallback-report", "report.tsv"], in: work)
        let got = T0156.keyPathRows(try work.text("report.tsv"))
        #expect(got.rows == T0156.lines(try work.text("f/\(target)/key-path-rows.tsv")))
        // One task for the class, a task id (which one is the orchestrator's choice).
        #expect(got.tasks.count == 1, "\(got.tasks)")
        #expect(got.tasks.allSatisfy { $0.utf8.count == 4 && $0.utf8.allSatisfy { $0 >= 0x30 && $0 <= 0x39 } }, "\(got.tasks)")
    }

    @Test(arguments: targets) func theProgramInModeCPrintsWhatTheEnglishProgramPrints(_ target: String) throws {
        // `zzProbe` tells a stored property's key path (`stored at 8`) from a wrapper's (`computed`).
        let work = try T0156.work()
        defer { work.remove() }
        #expect(try T0156.modeCOutput("f/\(target)/gikh", name: "c", in: work) == (try work.text("f/\(target)/expected.txt")))
    }

    @Test func aRootKnownFromDictionary5BeatsANameTheTargetDeclares() throws {
        // forms/Model: `@Environment(\.dismiss) private var dismiss` and `.environment(\.layoutDirection, …)`
        // beside an own `layoutDirection`; main: the same word with an unknown root stays Yiddish.
        let work = try T0156.work()
        defer { work.remove() }
        try T0156.gikh(["to-hybrid", "f/forms/gikh", "-o", "c"], in: work)
        let model = try T0145.code(work.root.appending(path: "c/Model.swift"))
        #expect(T0145.has(model, "@״סביבה(\\.dismiss) private var אַוועקשיקן"))
        #expect(T0145.has(model, "@״סביבה(\\.layoutDirection) var אויסלײג־ריכטונג"))
        #expect(T0145.has(model, ".סביבה(\\.layoutDirection, .רעכטס־צו־לינקס)"))
        #expect(T0145.has(try T0145.code(work.root.appending(path: "c/main.swift")), "[keyPath: \\.אויסלײג־ריכטונג]"))
    }

    @Test func aMemberTheFileDeclaresInAnExtensionStaysYiddish() throws {
        // An own extension member wins over the wrapper of the same name (experiment x2), so the
        // English name would silently mean the library's member.
        let work = try T0156.work()
        defer { work.remove() }
        let code = try T0156.convert(
            [
                "main": """
                import SwiftUI
                extension EnvironmentValues { var dismiss: Int { 1 } }
                struct Book { @Environment(\\.dismiss) var title }
                let k = \\EnvironmentValues.dismiss

                """
            ], name: "ext", in: work)["main"] ?? []
        #expect(T0145.has(code, "@״סביבה(\\.אַוועקשיקן) var טיטל"))
        #expect(T0145.has(code, "\\״סביבה־ווערטן.אַוועקשיקן"))
    }

    @Test func anOwnAttributeOfThatNameGivesNoRoot() throws {
        let work = try T0156.work()
        defer { work.remove() }
        let code = try T0156.convert(
            [
                "Model": "struct Book { var dismiss = 1 }\n",
                "main": """
                @propertyWrapper struct Environment<V> {
                    var wrappedValue: V
                    init(_ path: KeyPath<Book, V>) { wrappedValue = Book()[keyPath: path] }
                }
                struct Tag { @Environment(\\.dismiss) var title }

                """,
            ], name: "own", in: work)["main"] ?? []
        #expect(T0145.has(code, "@״סביבה(\\.אַוועקשיקן) var טיטל"))
    }

    // MARK: round trips

    @Test(arguments: targets) func modeBComesBackByteForByte(_ target: String) throws {
        let work = try T0156.work()
        defer { work.remove() }
        try T0156.gikh(["to-hybrid", "f/\(target)/gikh", "-o", "c"], in: work)
        try T0156.gikh(["to-yiddish", "c/Model.swift", "c/main.swift", "-o", "back"], in: work)
        try T0145.expectSameFiles(
            work.root.appending(path: "back"), work.fixtures.appending(path: "\(target)/gikh"), count: 2, "B→C→B of \(target)")
    }

    @Test(arguments: targets) func fromEnglishAndBack(_ target: String) throws {
        // A→B writes the Yiddish name in a key path like anywhere else; then B→C→B.
        let work = try T0156.work()
        defer { work.remove() }
        try T0156.gikh(["to-yiddish", "f/\(target)/english", "-o", "b"], in: work)
        try T0145.expectSameFiles(
            work.root.appending(path: "b"), work.fixtures.appending(path: "\(target)/gikh"), count: 2, "A→B of \(target)")
        try T0156.gikh(["to-hybrid", "b", "-o", "c"], in: work)
        for file in ["main", "Model"] {
            try T0156.expectGolden("c/\(file).swift", "f/\(target)/mode-c/\(file).swift.txt", in: work)
        }
        try T0156.gikh(["to-yiddish", "c/Model.swift", "c/main.swift", "-o", "back"], in: work)
        try T0145.expectSameFiles(work.root.appending(path: "back"), work.root.appending(path: "b"), count: 2, "A→B→C→B of \(target)")
    }

    // MARK: controls (they pass before the change and must keep passing)

    @Test func theEnglishProgramsPrintWhatIsExpected() throws {
        let work = try T0156.work()
        defer { work.remove() }
        for target in Self.targets {
            let sources = ["Model.swift", "main.swift"].map { work.fixtures.appending(path: "\(target)/english/\($0)").path }
            #expect(try T0156.build(sources, extra: [], name: "\(target)-english", in: work) == (try work.text("f/\(target)/expected.txt")))
        }
    }

    @Test func theProgramsOwnMembersStayYiddish() throws {
        let work = try T0156.work()
        defer { work.remove() }
        try T0156.gikh(["to-hybrid", "f/forms/gikh", "-o", "c", "--fallback-report", "report.tsv"], in: work)
        let main = try T0145.code(work.root.appending(path: "c/main.swift"))
        #expect(T0145.has(main, "\\.זײַט־צאָל)"))
        #expect(T0145.has(main, "\\״בוך.טיטל)"))
        #expect(T0145.has(main, "\\.עטיקעטן[0].נאָמען)"))
        #expect(T0145.has(main, "\\.self)"))
        // A member access that is not in a key path keeps the wrapper's name.
        #expect(T0145.has(main, ").צאָל)"))
        #expect(T0145.has(main, "ווערטן.אויסלײג־ריכטונג == "))
        let own = ["זײַט־צאָל", "טיטל", "עטיקעטן", "נאָמען"]
        #expect(T0156.keyPathRows(try work.text("report.tsv")).rows.allSatisfy { row in !own.contains { row.hasSuffix("\t" + $0) } })
    }

    @Test func aNameTheTargetDeclaresStaysYiddishOnItsOwnTypesAndWithAnUnknownRoot() throws {
        // shadow: the own `count` and `y`. `["ab"].map(\.count)` keeps the wrapper: without types
        // the two cannot be told apart, and the Yiddish name always compiles.
        let work = try T0156.work()
        defer { work.remove() }
        try T0156.gikh(["to-hybrid", "f/shadow/gikh", "-o", "c"], in: work)
        let main = try T0145.code(work.root.appending(path: "c/main.swift"))
        #expect(T0145.has(main, "shelves.מאַפּירן(\\.צאָל), shelves.מאַפּירן(\\Shelf.איגרעק))"))
        #expect(T0145.has(main, "[\"ab\"].מאַפּירן(\\.צאָל)"))
        #expect(T0145.has(main, "zzProbe(\\Shelf.איגרעק)"))
    }

    @Test func theTupleLabelRuleStillClaimsItsLabels() throws {
        let work = try T0156.work()
        defer { work.remove() }
        let english = "let pairs = [1, 2].enumerated().map(\\.offset)\n"
        try Data(english.utf8).write(to: work.root.appending(path: "t.swift"))
        try T0156.gikh(["to-yiddish", "t.swift", "-o", "tb"], in: work)
        try T0156.gikh(["to-hybrid", "tb", "-o", "tc", "--fallback-report", "t.tsv"], in: work)
        #expect(T0145.has(try T0145.code(work.root.appending(path: "tc/t.swift")), "\\.offset)"))
        #expect(try work.text("t.tsv").contains("\ttuple-label\t"))
        #expect(T0156.keyPathRows(try work.text("t.tsv")).rows.isEmpty)
    }
}
