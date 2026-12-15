// Tasks 0193, 0194 and 0197: what the held suites T0193_*, T0194_* and T0197_* share.
//
// Every program here is English text inside the test source. A test writes it to a temporary
// directory, converts it with the `gikh` of this build (`to-yiddish`, then `to-hybrid` with the
// compiled dictionaries and the computed target facts) and either compares what the English program
// and its Mode C print when compiled and run (Mode C is built as `gikh compile` builds: the implicit
// imports file, the library beside `gikh`), or reads the Mode C text and the fallback report.
// No Yiddish is written in these suites: where a test needs the Yiddish of a name it reads it from
// the Mode C line that declares the name. `Tests/Fixtures/T0156/support/Probe.swift` (`zzProbe`) is
// compiled beside both programs and never converted.

import Foundation
import Testing

/// A program: its English files (name without `.swift` → text) and what it prints.
struct T0193Program: Sendable, CustomTestStringConvertible {
    var name: String
    var files: [String: String]
    var prints: String
    /// English names that Mode C must not write in a key-path literal (text tests).
    var kept: [String] = []
    var testDescription: String { name }
}

enum T0193 {
    enum Outcome: Equatable, CustomStringConvertible {
        case printed(String)
        /// The step that said no (`to-yiddish`, `to-hybrid`, `swiftc`, the program) and its errors.
        case refused(String, String)
        var description: String {
            switch self {
            case .printed(let text): return "printed \(text.debugDescription)"
            case .refused(let step, let errors): return "refused at \(step): \(errors.prefix(900))"
            }
        }
    }

    /// A row of the fallback report.
    struct Row: Equatable {
        var file: String
        var line: String
        var fallbackClass: String
        var english: String
        var yiddish: String
    }

    struct Converted {
        /// The Mode C code lines (after the `#sourceLocation` line) of each file.
        var code: [String: [String]]
        var rows: [Row]
        func keyPathRows(_ english: String) -> [Row] { rows.filter { $0.fallbackClass == "key-path" && $0.english == english } }
    }

    static let probe: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/T0156/support/Probe.swift")
        .standardizedFileURL

    static func swiftc(_ arguments: [String], in work: URL) throws -> W08R.ProcessResult {
        try W08R.run(URL(filePath: "/usr/bin/xcrun"), ["swiftc", "-swift-version", "6"] + arguments, in: work)
    }

    static func run(_ sources: [String], _ extra: [String], name: String, in work: URL) throws -> Outcome {
        let executable = work.appending(path: name)
        let built = try swiftc(sources + [probe.path] + extra + ["-o", executable.path], in: work)
        guard built.status == 0 else { return .refused("swiftc", built.standardError) }
        let ran = try W08R.run(executable, [], in: work)
        guard ran.status == 0 else { return .refused("the program", ran.standardError) }
        return .printed(ran.standardOutput)
    }

    /// Writes the English files into `<work>/a` and returns their paths, sorted by name.
    static func write(_ program: T0193Program, in work: URL) throws -> [String] {
        let directory = work.appending(path: "a")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for (file, text) in program.files { try Data(text.utf8).write(to: directory.appending(path: "\(file).swift")) }
        return program.files.keys.sorted().map { directory.appending(path: "\($0).swift").path }
    }

    /// A→B into `<work>/b`, B→C into `<work>/c` with the fallback report; nil with an issue when
    /// a step says no. Also expects B→C→B to give Mode B back byte for byte.
    static func convert(
        _ program: T0193Program, _ extra: [String] = [], in work: URL,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> Converted? {
        _ = try write(program, in: work)
        let gikh = try W08R.gikhExecutable()
        let toB = try W08R.run(gikh, ["to-yiddish", "a", "-o", "b"], in: work)
        guard toB.status == 0 else {
            Issue.record("\(program.name): to-yiddish: \(toB)", sourceLocation: sourceLocation)
            return nil
        }
        let toC = try W08R.run(gikh, ["to-hybrid", "b", "-o", "c", "--fallback-report", "report.tsv"] + extra, in: work)
        guard toC.status == 0 else {
            Issue.record("\(program.name): to-hybrid: \(toC)", sourceLocation: sourceLocation)
            return nil
        }
        let names = program.files.keys.sorted()
        let back = try W08R.run(gikh, ["to-yiddish"] + names.map { "c/\($0).swift" } + ["-o", "back"], in: work)
        #expect(back.status == 0, "\(program.name): C→B: \(back)", sourceLocation: sourceLocation)
        var code: [String: [String]] = [:]
        for file in names {
            code[file] = try T0145.code(work.appending(path: "c/\(file).swift"))
            let b = try? Data(contentsOf: work.appending(path: "b/\(file).gikh"))
            let again = try? Data(contentsOf: work.appending(path: "back/\(file).gikh"))
            #expect(b != nil && b == again, "\(program.name)/\(file): B→C→B", sourceLocation: sourceLocation)
        }
        var rows: [Row] = []
        let report = String(decoding: try Data(contentsOf: work.appending(path: "report.tsv")), as: UTF8.self)
        for line in report.split(separator: "\n") {
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard fields.count == 7 else { continue }
            let file = (fields[0].split(separator: "/").last.map(String.init) ?? "").replacingOccurrences(of: ".gikh", with: "")
            rows.append(Row(file: file, line: fields[1], fallbackClass: fields[3], english: fields[5], yiddish: fields[6]))
        }
        return Converted(code: code, rows: rows)
    }

    static func converted(
        _ program: T0193Program, _ extra: [String] = [], sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> Converted? {
        let work = try W08R.temporaryDirectory("t0193")
        defer { try? FileManager.default.removeItem(at: work) }
        return try convert(program, extra, in: work, sourceLocation: sourceLocation)
    }

    /// What the English program prints, and what its Mode C does.
    static func outcomes(_ program: T0193Program, _ extra: [String] = []) throws -> (english: Outcome, modeC: Outcome) {
        let work = try W08R.temporaryDirectory("t0193")
        defer { try? FileManager.default.removeItem(at: work) }
        let english = try run(try write(program, in: work), [], name: "english-program", in: work)
        let gikh = try W08R.gikhExecutable()
        for (step, arguments) in [
            ("to-yiddish", ["to-yiddish", "a", "-o", "b"]),
            ("to-hybrid", ["to-hybrid", "b", "-o", "c"] + extra),
            ("implicit-imports", ["implicit-imports", "c/_GikhImplicitImports.swift"]),
        ] {
            let result = try W08R.run(gikh, arguments, in: work)
            guard result.status == 0 else { return (english, .refused(step, result.standardError)) }
        }
        let products = gikh.deletingLastPathComponent().path
        let sources = (program.files.keys.sorted() + ["_GikhImplicitImports"]).map { work.appending(path: "c/\($0).swift").path }
        return (english, try run(sources, ["-I", products, "-L", products, "-lביבליאָטעק"], name: "program", in: work))
    }

    /// The English program prints `program.prints`, and so does its Mode C.
    static func expectSameMeaning(
        _ program: T0193Program, _ extra: [String] = [], sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let got = try outcomes(program, extra)
        #expect(got.english == .printed(program.prints), "\(program.name): the English program", sourceLocation: sourceLocation)
        #expect(got.modeC == .printed(program.prints), "\(program.name): Mode C \(got.modeC)", sourceLocation: sourceLocation)
    }

    /// The text between `open` and the next `close` on the first line of `lines` that has `open`.
    static func between(_ open: String, _ close: String, in lines: [String]) -> String? {
        for line in lines {
            guard let start = line.range(of: open), let end = line.range(of: close, range: start.upperBound..<line.endIndex)
            else { continue }
            return String(line[start.upperBound..<end.lowerBound])
        }
        return nil
    }
}
