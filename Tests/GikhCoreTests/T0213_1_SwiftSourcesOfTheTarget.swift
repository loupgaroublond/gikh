// Task 0213: ruling 1 of the orchestrator on the review of task 0211 (evidence/W09/0211-review.md,
// R1; tentative): the facts of a target cover the imports of ALL its Swift sources, `.gikh` and
// `.swift` alike. An `import ZzLib` that stands only in a plain `.swift` file of the target makes
// the label rule of docs/b-to-c.md §4.18 stand back in the whole target, because the English
// program calls the member of ZzLib there (an extension member of an imported module is visible in
// every file of the target).
//
// What is pinned, on every path that produces facts: the English program and its Mode C print the
// same, or the compiler refuses Mode C; never different text. Where the interface is not settled
// by the rulings (naming the `.swift` files in one list with the `.gikh` files) the test is
// marked in the README.

import Foundation
import Testing

enum T0213Swift {
    static let call = #"""
        let xs = [3, 1, 2]
        print(xs.drop(while: { $0 > 2 }))

        """#
    static let printsOwn = "[\"the program\\'s own drop\"]\n"

    /// The review's R1 program: the import stands in `Glue.swift`, which stays English.
    static let glue = T0213.Target(
        name: "r1-import-in-a-swift-file", gikh: ["main": call], swift: ["Glue": "import ZzLib\n"], prints: printsOwn)

    /// The same, the import behind `#if canImport`.
    static let glueIf = T0213.Target(
        name: "r1-import-in-a-swift-file-behind-if", gikh: ["main": call],
        swift: ["Glue": "#if canImport(ZzLib)\nimport ZzLib\n#endif\n"], prints: printsOwn)

    /// A `.swift` file that declares something and imports the module besides.
    static let glueWithCode = T0213.Target(
        name: "r1-import-and-code-in-a-swift-file", gikh: ["main": call],
        swift: ["Glue": "import Foundation\nimport ZzLib\nfunc zzGlue() -> Int { 1 }\n"], prints: printsOwn)

    static let targets = [glue, glueIf, glueWithCode]

    /// Only modules the library knows, in a `.swift` file: the rule still applies.
    static let known = T0213.Target(
        name: "control-swift-file-imports-a-known-module",
        gikh: [
            "main": #"""
            import Foundation
            let xs = [3, 1, 2]
            print(Array(xs.drop(while: { $0 > 2 })), Array(Data([1, 2, 3]).subdata(in: 1..<3)))

            """#
        ],
        swift: ["Glue": "import Foundation\nfunc zzGlue() -> Int { 1 }\n"], prints: "[1, 2] [2, 3]\n")
}

@Suite(.serialized) struct T0213_1_SwiftSourcesOfTheTarget {

    // MARK: through the build plugin's own commands (red today)

    /// `target-facts` over the target's directory, then `transpile-for-build --target-facts`
    /// for each `.gikh` file: the same output or a refusal by the compiler.
    @Test(arguments: T0213Swift.targets) func pluginDirectory_anImportInASwiftFileIsSeen(_ target: T0213.Target) throws {
        let got = try #require(try T0213.run(target, .pluginDirectory))
        T0211.expectSameOrRefused(target.name, prints: target.prints, english: got.english, modeC: got.modeC)
    }

    /// The facts file says `unknown-import` for the module imported in the `.swift` file.
    @Test(arguments: T0213Swift.targets) func pluginDirectory_theFactsHaveTheImport(_ target: T0213.Target) throws {
        let got = try #require(try T0213.run(target, .pluginDirectory))
        #expect(T0213.unknownImports(got.factLines) == ["ZzLib"], "\(got.factLines)")
    }

    /// The rule stands back in the whole target: the call has no English label.
    @Test(arguments: T0213Swift.targets) func pluginDirectory_theRuleStandsBack(_ target: T0213.Target) throws {
        let got = try #require(try T0213.run(target, .pluginDirectory))
        for line in got.code["main"] ?? [] { #expect(try T0204.count("while", in: line) == 0, "\(line)") }
    }

    /// The files of the target named one by one (the `.gikh` files and the `.swift` files in one
    /// list, as the plugin has them from the target): the same output or a refusal by the
    /// compiler. Interface assumption: `target-facts` accepts a `.swift` file among its inputs.
    @Test(arguments: T0213Swift.targets) func pluginFileList_anImportInASwiftFileIsSeen(_ target: T0213.Target) throws {
        let got = try #require(try T0213.run(target, .pluginFileList))
        T0211.expectSameOrRefused(target.name, prints: target.prints, english: got.english, modeC: got.modeC)
        #expect(T0213.unknownImports(got.factLines) == ["ZzLib"], "\(got.factLines)")
    }

    // MARK: through `to-hybrid` over a directory of both kinds (red today)

    @Test(arguments: T0213Swift.targets) func toHybrid_anImportInASwiftFileIsSeen(_ target: T0213.Target) throws {
        let got = try #require(try T0213.run(target, .toHybrid))
        T0211.expectSameOrRefused(target.name, prints: target.prints, english: got.english, modeC: got.modeC)
    }

    @Test(arguments: T0213Swift.targets) func toHybrid_theRuleStandsBack(_ target: T0213.Target) throws {
        let got = try #require(try T0213.run(target, .toHybrid))
        #expect(got.restored.isEmpty, "\(got.restored)")
        for line in got.code["main"] ?? [] { #expect(try T0204.count("while", in: line) == 0, "\(line)") }
    }

    // MARK: controls (green today and after)

    /// A `.swift` file that imports only a module the library knows changes nothing: the facts
    /// have no `unknown-import`, the label is restored and Mode C means the same.
    @Test(arguments: [T0213.Flow.pluginDirectory, .toHybrid]) func control_aKnownImportInASwiftFileChangesNothing(_ flow: T0213.Flow) throws {
        let target = T0213Swift.known
        let got = try #require(try T0213.run(target, flow))
        #expect(got.english == .printed(target.prints), "\(got.english)")
        #expect(got.modeC == .printed(target.prints), "\(got.modeC)")
        #expect(T0213.unknownImports(got.factLines).isEmpty, "\(got.factLines)")
        let labelled = try (got.code["main"] ?? []).filter { try T0204.count("while", in: $0) > 0 }
        #expect(labelled.count == 1, "the label of drop(while:) is restored: \(got.code["main"] ?? [])")
    }
}
