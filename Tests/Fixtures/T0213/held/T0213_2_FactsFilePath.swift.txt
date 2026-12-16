// Task 0213: ruling 2 of the orchestrator on the review of task 0211 (evidence/W09/0211-review.md,
// R2 and the mutants M8, M10, M11, M16; tentative): the FACTS-FILE path is pinned. `gikh
// target-facts` writes the line `unknown-import` for a module the library does not know, in a
// `.gikh` file, also one behind `#if`; the line is read back as its own kind; and
// `transpile-for-build` leaves the Yiddish label, with `--target-facts` (the unknown module is
// in another file than the call) and without it.
//
// All of these are green on the implementation under review (`vnnypkru`) and must stay green. Each
// kills a mutant the review found alive (the table of evidence/W09/0213-mutation-run.md).

import Foundation
import Testing

enum T0213Facts {
    static let call = T0213Swift.call
    static let prints = T0213Swift.printsOwn

    /// The import stands in `Other.gikh`, the call in `main.gikh`: the file's own import check
    /// (the converted file's imports) does not help, only the facts of the target do.
    static func target(_ name: String, other: String) -> T0213.Target {
        T0213.Target(name: name, gikh: ["main": call, "Other": other], swift: [:], prints: prints)
    }

    static let plain = target("m10-import-in-another-file", other: "import ZzLib\nlet zzq = 1\n")
    static let ifCanImport = target(
        "m16-import-behind-if-canimport", other: "#if canImport(ZzLib)\nimport ZzLib\n#endif\nlet zzq = 1\n")
    static let ifElse = target(
        "m16-import-in-an-else-clause", other: "#if os(Linux)\nlet zzp = 0\n#else\nimport ZzLib\n#endif\nlet zzq = 1\n")
    static let ifNested = target(
        "m16-import-in-a-nested-if",
        other: "#if os(macOS) || os(Linux)\n#if canImport(ZzLib)\nimport ZzLib\n#endif\n#endif\nlet zzq = 1\n")
    static let imports = [plain, ifCanImport, ifElse, ifNested]

    /// Only the library's member, no module of the project: the `drop(while:)` is the library's.
    static let libraryOnly = T0213.Target(
        name: "library-member-no-import",
        gikh: ["main": "let xs = [3, 1, 2]\nprint(Array(xs.drop(while: { $0 > 2 })))\n"], swift: [:], prints: "[1, 2]\n")

    /// Known modules in two files.
    static let known = T0213.Target(
        name: "control-known-modules-two-files",
        gikh: [
            "main": #"""
            import Foundation
            let xs = [3, 1, 2]
            print(Array(xs.drop(while: { $0 > 2 })), Array(Data([1, 2, 3]).subdata(in: 1..<3)))

            """#,
            "Other": "import Foundation\nlet zzq = 1\n",
        ], swift: [:], prints: "[1, 2] [2, 3]\n")
}

@Suite(.serialized) struct T0213_2_FactsFilePath {

    // MARK: the facts file, written (kills M10 and M16)

    /// `target-facts` writes exactly one `unknown-import` line, for the module, for an import in
    /// another file than the call, also behind `#if` in any clause shape.
    @Test(arguments: T0213Facts.imports) func theFactsFileHasTheUnknownImport(_ target: T0213.Target) throws {
        let got = try #require(try T0213.run(target, .pluginDirectory))
        #expect(T0213.unknownImports(got.factLines) == ["ZzLib"], "\(got.factLines)")
        // The line is one kind of a file that still starts with its header.
        #expect(got.factLines.first?.count == 1, "\(got.factLines)")
    }

    // MARK: the facts file, read (kills M11, and M10 and M16 through the program)

    /// Through the facts file the call keeps its Yiddish label: no English `while` label in
    /// `main`, and the English program and its Mode C print the same or the compiler refuses.
    @Test(arguments: T0213Facts.imports) func throughTheFactsFileTheLabelIsLeft(_ target: T0213.Target) throws {
        let got = try #require(try T0213.run(target, .pluginDirectory))
        T0211.expectSameOrRefused(target.name, prints: target.prints, english: got.english, modeC: got.modeC)
        for line in got.code["main"] ?? [] { #expect(try T0204.count("while", in: line) == 0, "\(line)") }
    }

    // MARK: no facts at all (kills M8)

    /// `transpile-for-build` without `--target-facts` is the opt-out: the Yiddish label stays
    /// even where the call names the other module's own member.
    @Test(arguments: [T0213Facts.plain, T0213Facts.ifCanImport]) func withoutFactsAnOwnMemberIsNeverReplaced(_ target: T0213.Target) throws {
        let got = try #require(try T0213.run(target, .withoutFacts))
        T0211.expectSameOrRefused(target.name, prints: target.prints, english: got.english, modeC: got.modeC)
        for line in got.code["main"] ?? [] { #expect(try T0204.count("while", in: line) == 0, "\(line)") }
    }

    /// Without facts nothing is restored, also where the library's own member is meant: the rule
    /// needs the target's facts.
    @Test func withoutFactsNothingIsRestored() throws {
        let got = try #require(try T0213.run(T0213Facts.libraryOnly, .withoutFacts))
        #expect(!(got.code["main"] ?? []).isEmpty)
        for line in got.code["main"] ?? [] { #expect(try T0204.count("while", in: line) == 0, "\(line)") }
    }

    // MARK: controls (green today and after)

    /// Where the target imports only modules the library knows, the facts file has no
    /// `unknown-import` and `transpile-for-build --target-facts` restores the label.
    @Test func control_knownModulesGetTheirLabelsThroughTheFactsFile() throws {
        let target = T0213Facts.known
        let got = try #require(try T0213.run(target, .pluginDirectory))
        #expect(T0213.unknownImports(got.factLines).isEmpty, "\(got.factLines)")
        #expect(got.english == .printed(target.prints), "\(got.english)")
        #expect(got.modeC == .printed(target.prints), "\(got.modeC)")
        let labelled = try (got.code["main"] ?? []).filter { try T0204.count("while", in: $0) > 0 }
        #expect(labelled.count == 1, "\(got.code["main"] ?? [])")
    }

    /// The library's member with no module of the project: the label is restored through the
    /// facts file, and Mode C means the same.
    @Test func control_theLibrarysMemberIsRestoredThroughTheFactsFile() throws {
        let target = T0213Facts.libraryOnly
        let got = try #require(try T0213.run(target, .pluginDirectory))
        #expect(got.english == .printed(target.prints), "\(got.english)")
        #expect(got.modeC == .printed(target.prints), "\(got.modeC)")
        #expect(T0213.unknownImports(got.factLines).isEmpty, "\(got.factLines)")
    }
}
