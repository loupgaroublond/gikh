// Task 0130, finding F2, the cause (D-0103): `gikh scan --built` refuses an index store that has
// no unit for a source file of the project, instead of reporting from what is there.
//
// F2 arose in check W09.0, which indexed each app with one `xcrun swiftc -typecheck
// -parse-as-library … -index-store-path` over all its files. That writes ONE unit, which holds
// the last file only (measured, evidence/W08/0130-tests-report.md §1). The scan then saw one file
// per app, and a member that another file declares in an extension of a framework type looked
// like a framework symbol (`Swift.Array average(of:)`). Every test here goes through the real
// chain: `xcrun swiftc` and the `gikh` executable of this build.
//
// Pinned:
// - a project `.swift` file with no unit is missing when its top-level directory under the
//   project (the first component of its path) holds, at any depth, a file that has a unit; a
//   file directly in the project directory, when another file directly in it has a unit. Then:
//   exit 2, nothing on standard output, standard error starts with `gikh: `, has the word
//   `incomplete` and names the file by its path relative to the project; in every format;
// - a store with no unit for any source file of the project: exit 2 likewise;
// - not a reason to refuse: a file that is empty or holds only a comment (the index writes a unit
//   for it, naming it as main file, with no record: "a unit without occurrences" is not "no
//   unit"); `Package.swift`; files under a directory whose name starts with `.`; a `.swift` file
//   in a top-level directory none of whose files has a unit (a target the build did not
//   compile: the viewer app's `Harness/main.swift`, a package's `Tests/`).
// Not pinned: the rest of the wording; `--dump-index` on such a store.
//
// The configuration has no group, so no symbol graph is extracted and every framework use is an
// unresolved row; tests read the status, the streams and the signature column only.

import Foundation
import Testing
import GikhCore

@Suite struct T0130_5_ScanIncompleteStore {

    static let own = """
        extension Sequence {
            func tally(of keyPath: KeyPath<Element, Double>) -> Double {
                var total = 0.0
                for element in self { total += element[keyPath: keyPath] }
                return total
            }
        }
        extension Array {
            init(twice element: Element) { self = [element, element] }
        }

        """

    static let use = """
        struct Reading {
            var value: Double
        }
        func f(readings: [Reading]) -> Double {
            let twice = Array(twice: 2.0)
            let framework = Array(repeating: 1.0, count: 2)
            return readings.tally(of: \\.value) + twice[0] + framework[0]
        }

        """

    static let config =
        "format: 1\ndeploymentTarget: \"27.0\"\numbrella: ביבליאטעק\ngroups: []\ninterfaces: []\nfallbackTasks: []\n"

    enum Store {
        /// W09.0's way: one `swiftc -typecheck` over the files, started in their directory.
        case oneUnit
        /// One unit per file: `swiftc -c`, the object files written beside the store.
        case unitPerFile
    }

    /// Writes `files` (path relative to the project → text) into T/proj, indexes `indexed` (the
    /// paths to compile, all in one directory for `.oneUnit`) and runs `gikh scan proj --built built`.
    static func scan(
        files: [String: String], indexed: [String], store: Store, format: String = "table"
    ) throws -> W08R.ProcessResult {
        let t = try W08R.temporaryDirectory("t0130-scan")
        defer { try? FileManager.default.removeItem(at: t) }
        let project = t.appending(path: "proj")
        for (path, text) in files { try W08R.write(text, to: project.appending(path: path)) }
        try W08R.write(config, to: t.appending(path: "config.yaml"))
        try W08R.write("format: 1\nsymbols: []\n", to: t.appending(path: "selection.yaml"))
        let built = t.appending(path: "built")
        try FileManager.default.createDirectory(at: built.appending(path: "objects"), withIntermediateDirectories: true)
        let common = ["-parse-as-library", "-module-name", "App", "-index-store-path", built.appending(path: "index").path]
        let index: W08R.ProcessResult
        switch store {
        case .oneUnit:
            let directory = project.appending(path: indexed[0]).deletingLastPathComponent()
            let names = indexed.map { "./" + ($0.split(separator: "/").last.map(String.init) ?? $0) }
            index = try W08R.xcrun(["swiftc", "-typecheck"] + common + names, in: directory)
        case .unitPerFile:
            index = try W08R.xcrun(
                ["swiftc", "-c"] + common + indexed.map { project.appending(path: $0).path }, in: built.appending(path: "objects"))
        }
        guard index.status == 0 else { throw W08RFailure("swiftc failed: \(index)") }
        return try W08R.gikh(
            [
                "scan", "proj", "--built", "built", "--config", "config.yaml", "--selection", "selection.yaml",
                "--manifest", W08.fixtureURL("scan/manifest.yaml").path,
                "--macros", W08.fixtureURL("scan/macros-and-selectors.yaml").path,
                "--lexicon", W08.fixtureURL("scan/lexicon").path, "--cache", t.appending(path: "cache").path,
                "--format", format,
            ], in: t)
    }

    /// The signature column of the table rows.
    static func signatures(_ result: W08R.ProcessResult) -> [String] {
        result.standardOutput.split(separator: "\n").compactMap { line -> String? in
            let columns = line.split(separator: " ", omittingEmptySubsequences: true)
            guard columns.count >= 3, columns[0] == "covered" || columns[0] == "untranslated" else { return nil }
            return String(columns[2])
        }
    }

    static func expectRefused(
        _ result: W08R.ProcessResult, naming file: String, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        #expect(result.status == 2, "\(result)", sourceLocation: sourceLocation)
        #expect(result.standardOutput.isEmpty, "\(result)", sourceLocation: sourceLocation)
        #expect(result.standardError.hasPrefix("gikh: "), "\(result)", sourceLocation: sourceLocation)
        #expect(result.standardError.contains("incomplete"), "the message does not say «incomplete»:\n\(result)", sourceLocation: sourceLocation)
        #expect(result.standardError.contains(file), "the message does not name \(file):\n\(result)", sourceLocation: sourceLocation)
    }

    static let twoFiles = ["Sources/own.swift": own, "Sources/use.swift": use]

    // MARK: Refused (fail at the head: exit 0 and a report)

    /// W09.0's store: the unit holds `use.swift`; `own.swift` has none.
    @Test(arguments: ["table", "yaml", "diff"])
    func theOneUnitStoreOfW090IsRefusedNamingTheFileWithoutAUnit(_ format: String) throws {
        let result = try Self.scan(
            files: Self.twoFiles, indexed: ["Sources/own.swift", "Sources/use.swift"], store: .oneUnit, format: format)
        Self.expectRefused(result, naming: "Sources/own.swift")
        #expect(!result.standardError.contains("Sources/use.swift"), "use.swift has a unit:\n\(result)")
    }

    /// A unit per file, but one file of the directory was not compiled.
    @Test func aStoreThatLacksOneFileOfADirectoryIsRefused() throws {
        var files = Self.twoFiles
        files["Sources/extra.swift"] = "func extra() -> Int { 1 }\n"
        let result = try Self.scan(files: files, indexed: ["Sources/own.swift", "Sources/use.swift"], store: .unitPerFile)
        Self.expectRefused(result, naming: "Sources/extra.swift")
    }

    /// The file without a unit is in another subdirectory of the top-level directory that has
    /// units (`Sources/App/Views/…` compiled, `Sources/App/Model.swift` not).
    @Test func aFileWithoutAUnitInASiblingSubdirectoryOfTheSameTopLevelDirectoryIsRefused() throws {
        let files = [
            "Sources/App/Views/own.swift": Self.own, "Sources/App/Views/use.swift": Self.use,
            "Sources/App/Model.swift": "func model() -> Int { 1 }\n", "Sources/Other/Deep/more.swift": "func more() -> Int { 2 }\n",
        ]
        let result = try Self.scan(
            files: files, indexed: ["Sources/App/Views/own.swift", "Sources/App/Views/use.swift"], store: .unitPerFile)
        Self.expectRefused(result, naming: "Sources/App/Model.swift")
        #expect(result.standardError.contains("Sources/Other/Deep/more.swift"), "\(result)")
    }

    /// Files directly in the project directory: one has a unit, the other has none.
    @Test func aFileWithoutAUnitDirectlyInTheProjectDirectoryIsRefusedWhenAnotherThereHasOne() throws {
        let result = try Self.scan(
            files: ["use.swift": Self.use, "own.swift": Self.own, "extra.swift": "func extra() -> Int { 1 }\n"],
            indexed: ["own.swift", "use.swift"], store: .unitPerFile)
        Self.expectRefused(result, naming: "extra.swift")
    }

    /// The one-unit store whose last file holds only a comment: no occurrence at all, and today
    /// "0 symbols", exit 0. The file with code has no unit.
    @Test func aOneUnitStoreWithoutAnyOccurrenceIsRefused() throws {
        let result = try Self.scan(
            files: ["Sources/a.swift": "func f() -> Int { [1].count }\n", "Sources/z.swift": "// only a comment\n"],
            indexed: ["Sources/a.swift", "Sources/z.swift"], store: .oneUnit)
        Self.expectRefused(result, naming: "Sources/a.swift")
    }

    /// A store that has no unit for any source file of the project (another program's store).
    @Test func aStoreWithNoUnitForAnySourceFileOfTheProjectIsRefused() throws {
        let t = try W08R.temporaryDirectory("t0130-foreign")
        defer { try? FileManager.default.removeItem(at: t) }
        // The store is that of a file outside the project.
        try W08R.write("func other() -> Int { [1].count }\n", to: t.appending(path: "elsewhere/other.swift"))
        for (path, text) in Self.twoFiles { try W08R.write(text, to: t.appending(path: "proj/" + path)) }
        try W08R.write(Self.config, to: t.appending(path: "config.yaml"))
        try FileManager.default.createDirectory(at: t.appending(path: "built/objects"), withIntermediateDirectories: true)
        let index = try W08R.xcrun(
            [
                "swiftc", "-c", "-parse-as-library", "-module-name", "Other", "-index-store-path", "../index",
                t.appending(path: "elsewhere/other.swift").path,
            ], in: t.appending(path: "built/objects"))
        guard index.status == 0 else { throw W08RFailure("swiftc failed: \(index)") }
        let result = try W08R.gikh(
            [
                "scan", "proj", "--built", "built", "--config", "config.yaml",
                "--manifest", W08.fixtureURL("scan/manifest.yaml").path,
                "--macros", W08.fixtureURL("scan/macros-and-selectors.yaml").path,
                "--lexicon", W08.fixtureURL("scan/lexicon").path, "--cache", t.appending(path: "cache").path,
            ], in: t)
        Self.expectRefused(result, naming: "Sources/own.swift")
    }

    // MARK: Not refused (pass at the head; must still pass)

    /// With a unit per file the scan runs, and the own extension members are not reported.
    @Test func withAUnitPerFileTheScanRunsAndTheOwnExtensionMembersAreNotReported() throws {
        let result = try Self.scan(
            files: Self.twoFiles, indexed: ["Sources/own.swift", "Sources/use.swift"], store: .unitPerFile)
        #expect(result.status == 0, "\(result)")
        let signatures = Self.signatures(result)
        #expect(signatures.contains("init(repeating:count:)"), "the framework initializer has no row:\n\(result)")
        #expect(!signatures.contains("tally(of:)") && !signatures.contains("init(twice:)"), "\(result)")
    }

    /// Files the build never compiles, and files without code, are no reason to refuse.
    @Test func filesOutsideTheBuildAndFilesWithoutCodeAreNoReasonToRefuse() throws {
        var files = Self.twoFiles
        files["Sources/comment.swift"] = "// only a comment\n"
        files["Sources/empty.swift"] = ""
        files["Package.swift"] = "// swift-tools-version: 6.0\nimport PackageDescription\nlet package = Package(name: \"App\")\n"
        files[".build/checkouts/dep/Sources/dep.swift"] = "func dep() -> Int { 1 }\n"
        files[".swiftpm/x.swift"] = "func hidden() -> Int { 1 }\n"
        files["Harness/main.swift"] = "print(\"a tool of another target\")\n"
        files["Tests/AppTests/tests.swift"] = "func test() -> Int { 1 }\n"
        files["Tools/gen/deep/tool.swift"] = "func tool() -> Int { 1 }\n"
        files["script.swift"] = "print(\"a script directly in the project directory; no file there has a unit\")\n"
        let result = try Self.scan(
            files: files,
            indexed: ["Sources/comment.swift", "Sources/empty.swift", "Sources/own.swift", "Sources/use.swift"],
            store: .unitPerFile)
        #expect(result.status == 0, "\(result)")
        #expect(result.standardError.isEmpty, "\(result)")
        #expect(Self.signatures(result).contains("init(repeating:count:)"), "\(result)")
    }
}
