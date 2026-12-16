// Task 0213: what the held suites T0213_* share, on top of T0193Support, T0204Support and
// T0211Support.
//
// A TARGET of the program is a directory holding `.gikh` files and, beside them, plain Swift
// files that stay English (as in a SwiftPM plugin target). Every program is English text inside
// the test source; the `.gikh` files are made by `gikh to-yiddish` at test time, so no Yiddish
// word is written here. The module `ZzLib` (which the wrapper library does not know) is
// converted and built as in T0211Support.

import Foundation
import Testing

enum T0213 {
    /// A program of one target: the files that become `.gikh`, the files that stay English
    /// Swift, and what the English program prints.
    struct Target: Sendable, CustomTestStringConvertible {
        var name: String
        /// File name without extension → English text; the file is `<name>.gikh` in the target.
        var gikh: [String: String]
        /// File name without extension → English text; the file stays `<name>.swift`.
        var swift: [String: String]
        var prints: String
        var library: [String: String] = ["ZzLib": T0211Rulings.ownDrop]
        var testDescription: String { name }
    }

    /// How the target is converted.
    enum Flow: Sendable, CustomStringConvertible {
        /// As the build plugin does: `gikh target-facts <the target directory> -o facts.txt`, then
        /// `gikh transpile-for-build <file.gikh> <out> --target-facts facts.txt` for each `.gikh`
        /// file; the `.swift` files are compiled as they are.
        case pluginDirectory
        /// The same, with the target's files named one by one in one list: the `.gikh` files and
        /// the `.swift` files (the plugin has all of them from `SourceModuleTarget`).
        case pluginFileList
        /// `gikh transpile-for-build <file.gikh> <out>` for each `.gikh` file, WITHOUT
        /// `--target-facts`.
        case withoutFacts
        /// `gikh to-hybrid <the target directory> -o c`.
        case toHybrid
        var description: String {
            switch self {
            case .pluginDirectory: return "plugin, directory"
            case .pluginFileList: return "plugin, file list"
            case .withoutFacts: return "transpile-for-build without facts"
            case .toHybrid: return "to-hybrid"
            }
        }
    }

    struct Result {
        var english: T0193.Outcome
        var modeC: T0193.Outcome
        /// The lines of the facts file (plugin flows), tab-separated fields; empty otherwise.
        var factLines: [[String]]
        /// File → the Mode C code lines (after the `#sourceLocation` line).
        var code: [String: [String]]
        /// The rows of class `untranslated` of the fallback report (`toHybrid` only).
        var restored: [T0211.Row]
    }

    /// The facts file's `unknown-import` modules, as the file says them.
    static func unknownImports(_ lines: [[String]]) -> [String] {
        lines.filter { $0.count == 2 && $0[0] == "unknown-import" }.map { $0[1] }
    }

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

    /// Runs the English program and its Mode C by `flow`.
    static func run(_ target: Target, _ flow: Flow, sourceLocation: Testing.SourceLocation = #_sourceLocation) throws -> Result? {
        let work = try W08R.temporaryDirectory("t0213")
        defer { try? FileManager.default.removeItem(at: work) }
        let fm = FileManager.default
        let gikh = try W08R.gikhExecutable()
        func step(_ arguments: [String], expecting: Int32 = 0) throws -> Bool {
            let result = try W08R.run(gikh, arguments, in: work)
            guard result.status == expecting else {
                Issue.record("\(target.name) (\(flow)): gikh \(arguments.joined(separator: " ")): \(result)", sourceLocation: sourceLocation)
                return false
            }
            return true
        }

        // The module: converted as a target of its own.
        let library = T0193Program(name: target.name + "/ZzLib", files: target.library, prints: "")
        guard try T0211.convert(library, in: work.appending(path: "library")) != nil else { return nil }

        // English: every file of the target as `.swift`.
        let english = work.appending(path: "english")
        try fm.createDirectory(at: english, withIntermediateDirectories: true)
        for (name, text) in target.gikh.merging(target.swift, uniquingKeysWith: { a, _ in a }) {
            try Data(text.utf8).write(to: english.appending(path: "\(name).swift"))
        }
        // A→B of the `.gikh` files only; the `.swift` files are put beside them.
        let source = work.appending(path: "source")
        try fm.createDirectory(at: source, withIntermediateDirectories: true)
        for (name, text) in target.gikh { try Data(text.utf8).write(to: source.appending(path: "\(name).swift")) }
        guard try step(["to-yiddish", "source", "-o", "t"]) else { return nil }
        let t = work.appending(path: "t")
        for (name, text) in target.swift { try Data(text.utf8).write(to: t.appending(path: "\(name).swift")) }
        try fm.createDirectory(at: work.appending(path: "c"), withIntermediateDirectories: true)

        var factLines: [[String]] = []
        var restored: [T0211.Row] = []
        let gikhNames = target.gikh.keys.sorted()
        switch flow {
        case .toHybrid:
            guard try step(["to-hybrid", "t", "-o", "c", "--fallback-report", "report.tsv"]) else { return nil }
            restored = try T0211.rows(work.appending(path: "report.tsv")).filter { $0.fallbackClass == "untranslated" }
        case .pluginDirectory, .pluginFileList, .withoutFacts:
            let inputs: [String]
            if flow == .pluginFileList {
                inputs = gikhNames.map { "t/\($0).gikh" } + target.swift.keys.sorted().map { "t/\($0).swift" }
            } else {
                inputs = ["t"]
            }
            if flow != .withoutFacts {
                guard try step(["target-facts"] + inputs + ["-o", "facts.txt"]) else { return nil }
                let facts = String(decoding: try Data(contentsOf: work.appending(path: "facts.txt")), as: UTF8.self)
                factLines = facts.split(separator: "\n").map { $0.split(separator: "\t", omittingEmptySubsequences: false).map(String.init) }
            }
            for name in gikhNames {
                let arguments = ["transpile-for-build", "t/\(name).gikh", "c/\(name).swift"]
                guard try step(arguments + (flow == .withoutFacts ? [] : ["--target-facts", "facts.txt"])) else { return nil }
            }
            for name in target.swift.keys {
                try fm.copyItem(at: t.appending(path: "\(name).swift"), to: work.appending(path: "c/\(name).swift"))
            }
            guard try step(["implicit-imports", "c/_GikhImplicitImports.swift"] + gikhNames.map { "t/\($0).gikh" }) else { return nil }
        }
        if flow == .toHybrid {
            guard try step(["implicit-imports", "c/_GikhImplicitImports.swift"]) else { return nil }
        }
        var code: [String: [String]] = [:]
        for name in gikhNames { code[name] = try T0145.code(work.appending(path: "c/\(name).swift")) }

        func paths(_ part: String, _ kind: String, _ names: [String]) -> [String] {
            names.map { work.appending(path: "\(part)/\(kind)/\($0).swift").path }
        }
        let allNames = Array(target.gikh.keys) + Array(target.swift.keys)
        let englishOutcome = try build(
            library: paths("library", "a", target.library.keys.sorted()),
            program: allNames.sorted().map { english.appending(path: "\($0).swift").path }, flags: [], out: "english-out", in: work)
        let modeC = try build(
            library: paths("library", "c", target.library.keys.sorted() + ["_GikhImplicitImports"]),
            program: (allNames.sorted() + ["_GikhImplicitImports"]).map { work.appending(path: "c/\($0).swift").path },
            flags: try T0211.libraryFlags(), out: "modeC-out", in: work)
        return Result(english: englishOutcome, modeC: modeC, factLines: factLines, code: code, restored: restored)
    }
}
