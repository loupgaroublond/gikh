// Task 0211: what the held suites T0211_* share, on top of T0193Support and T0204Support.
//
// As there: every program is English text inside the test source, converted at test time by the
// `gikh` of this build. No Yiddish is written here: the library's name is read from the products
// directory, and Yiddish texts are compared by Unicode scalars (`W08R.sameScalars`), never `==`.

import Foundation
import Testing

enum T0211 {
    /// A row of the fallback report, with its position.
    struct Row: CustomStringConvertible {
        var file: String
        var line: Int
        /// 1-based, in Unicode scalars of the Mode B line as written (docs/b-to-c.md §4.11).
        var column: Int
        var fallbackClass: String
        var task: String
        var english: String
        var yiddish: String
        var description: String { "\(file):\(line):\(column) \(fallbackClass) \(english)" }
    }

    static func rows(_ url: URL) throws -> [Row] {
        var rows: [Row] = []
        let report = String(decoding: try Data(contentsOf: url), as: UTF8.self)
        for line in report.split(separator: "\n") {
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard fields.count == 7, let number = Int(fields[1]), let column = Int(fields[2]) else { continue }
            let file = (fields[0].split(separator: "/").last.map(String.init) ?? "").replacingOccurrences(of: ".gikh", with: "")
            rows.append(
                Row(
                    file: file, line: number, column: column, fallbackClass: fields[3], task: fields[4], english: fields[5],
                    yiddish: fields[6]))
        }
        return rows
    }

    struct Converted {
        /// File → the Mode B lines exactly as written (with direction marks).
        var modeB: [String: [String]]
        /// File → the Mode C code lines.
        var code: [String: [String]]
        var rows: [Row]
        /// The rows of class `untranslated` (the label rule of §4.18).
        var restored: [Row] { rows.filter { $0.fallbackClass == "untranslated" } }
    }

    /// A→B and B→C with the report, in a directory of its own. Nil with an issue when a step
    /// says no.
    static func converted(
        _ program: T0193Program, _ extra: [String] = [], sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> Converted? {
        let work = try W08R.temporaryDirectory("t0211")
        defer { try? FileManager.default.removeItem(at: work) }
        return try convert(program, extra, in: work, sourceLocation: sourceLocation)
    }

    /// The same inside `directory` (`a`, `b`, `c`, `report.tsv` are made there).
    static func convert(
        _ program: T0193Program, _ extra: [String] = [], in directory: URL,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> Converted? {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        _ = try T0193.write(program, in: directory)
        let gikh = try W08R.gikhExecutable()
        for arguments in [
            ["to-yiddish", "a", "-o", "b"], ["to-hybrid", "b", "-o", "c", "--fallback-report", "report.tsv"] + extra,
            ["implicit-imports", "c/_GikhImplicitImports.swift"],
        ] {
            let result = try W08R.run(gikh, arguments, in: directory)
            guard result.status == 0 else {
                Issue.record("\(program.name): \(arguments[0]): \(result)", sourceLocation: sourceLocation)
                return nil
            }
        }
        var modeB: [String: [String]] = [:]
        var code: [String: [String]] = [:]
        for file in program.files.keys {
            modeB[file] = try T0204.lines(directory.appending(path: "b/\(file).gikh"))
            code[file] = try T0145.code(directory.appending(path: "c/\(file).swift"))
        }
        return Converted(modeB: modeB, code: code, rows: try rows(directory.appending(path: "report.tsv")))
    }

    /// `-I`, `-L` and `-l` for the wrapper library that stands beside `gikh`: the one static
    /// library there whose name is not ASCII.
    static func libraryFlags() throws -> [String] {
        let products = try W08R.gikhExecutable().deletingLastPathComponent()
        let names = try FileManager.default.contentsOfDirectory(atPath: products.path)
        let library = try #require(
            names.first { $0.hasPrefix("lib") && $0.hasSuffix(".a") && !$0.unicodeScalars.allSatisfy(\.isASCII) },
            "no wrapper library beside gikh")
        return ["-I", products.path, "-L", products.path, "-l" + library.dropFirst(3).dropLast(2)]
    }

    /// True if the outcome is a refusal by the compiler.
    static func isCompilerRefusal(_ outcome: T0193.Outcome) -> Bool {
        if case .refused(let step, _) = outcome { return step == "swiftc" }
        return false
    }

    /// The safety property: the English program prints `prints`, and its Mode C either prints the
    /// same or is refused by the compiler. It never compiles into a program that prints
    /// something else.
    static func expectSameOrRefused(
        _ name: String, prints: String, english: T0193.Outcome, modeC: T0193.Outcome,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        #expect(english == .printed(prints), "\(name): the English program \(english)", sourceLocation: sourceLocation)
        #expect(
            modeC == .printed(prints) || isCompilerRefusal(modeC),
            "\(name): Mode C is neither the same nor refused by the compiler: \(modeC)", sourceLocation: sourceLocation)
    }

    // MARK: a project of two modules

    /// A module `ZzLib` (the wrapper library does not know it) and a program that imports it.
    struct Project: Sendable, CustomTestStringConvertible {
        var name: String
        /// The files of the module `ZzLib`.
        var library: [String: String]
        /// The files of the program.
        var program: [String: String]
        var prints: String
        var testDescription: String { name }
    }

    struct ProjectResult {
        var english: T0193.Outcome
        var modeC: T0193.Outcome
        /// The conversion of the program (not of the module).
        var converted: Converted?
    }

    /// Builds the module and the program from `sources` (file paths) in `<work>/<out>`.
    private static func build(
        library: [String], program: [String], flags: [String], out: String, in work: URL
    ) throws -> T0193.Outcome {
        let directory = work.appending(path: out)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let module = try T0193.swiftc(
            ["-parse-as-library", "-emit-module", "-emit-library", "-static", "-module-name", "ZzLib"] + library + flags
                + ["-emit-module-path", directory.appending(path: "ZzLib.swiftmodule").path, "-o", directory.appending(path: "libZzLib.a").path],
            in: work)
        guard module.status == 0 else { return .refused("swiftc of the module", module.standardError) }
        let executable = directory.appending(path: "program")
        let built = try T0193.swiftc(
            program + flags + ["-I", directory.path, "-L", directory.path, "-lZzLib", "-o", executable.path], in: work)
        guard built.status == 0 else { return .refused("swiftc", built.standardError) }
        let ran = try W08R.run(executable, [], in: work)
        guard ran.status == 0 else { return .refused("the program", ran.standardError) }
        return .printed(ran.standardOutput)
    }

    /// The English project built and run, and its Mode C: each of the two targets converted on
    /// its own (A→B, B→C with the facts of its own files, `extra` for the program only), then
    /// built the same way with the wrapper library.
    static func outcomes(_ project: Project, _ extra: [String] = []) throws -> ProjectResult {
        let work = try W08R.temporaryDirectory("t0211")
        defer { try? FileManager.default.removeItem(at: work) }
        let library = T0193Program(name: project.name + "/ZzLib", files: project.library, prints: "")
        let program = T0193Program(name: project.name, files: project.program, prints: project.prints)
        func paths(_ target: T0193Program, _ part: String, _ kind: String) -> [String] {
            var names = target.files.keys.sorted()
            if kind == "c" { names.append("_GikhImplicitImports") }
            return names.map { work.appending(path: "\(part)/\(kind)/\($0).swift").path }
        }
        guard try convert(library, in: work.appending(path: "library")) != nil else {
            return ProjectResult(english: .refused("the module's conversion", ""), modeC: .refused("the module's conversion", ""))
        }
        let converted = try convert(program, extra, in: work.appending(path: "program"))
        let english = try build(
            library: paths(library, "library", "a"), program: paths(program, "program", "a"), flags: [], out: "english", in: work)
        guard converted != nil else { return ProjectResult(english: english, modeC: .refused("to-hybrid", "")) }
        let modeC = try build(
            library: paths(library, "library", "c"), program: paths(program, "program", "c"), flags: try libraryFlags(),
            out: "modeC", in: work)
        return ProjectResult(english: english, modeC: modeC, converted: converted)
    }

    // MARK: rows

    /// True if the Mode B line of `row` has the row's Yiddish text at the row's column (1-based,
    /// in scalars), compared by scalars.
    static func isAtItsLabel(_ row: Row, in converted: Converted) -> Bool {
        guard let lines = converted.modeB[row.file], row.line >= 1, row.line <= lines.count else { return false }
        let line = Array(lines[row.line - 1].unicodeScalars)
        let word = Array(row.yiddish.unicodeScalars)
        let start = row.column - 1
        guard start >= 0, !word.isEmpty, start + word.count <= line.count else { return false }
        return Array(line[start..<(start + word.count)]) == word
    }

    /// The restored labels of `file`, as (line, English), in the report's order.
    static func restored(_ converted: Converted, _ file: String = "main") -> [String] {
        converted.restored.filter { $0.file == file }.map { "\($0.line) \($0.english)" }
    }
}
