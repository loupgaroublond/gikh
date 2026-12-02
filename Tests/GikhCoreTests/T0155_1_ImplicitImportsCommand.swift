// Tasks 0155 and 0146 (D-0120): the one command that writes a target's extra generated source, used by the
// build plugin (SwiftPM and Xcode) and, as the same text, by `gikh compile`:
//
//   gikh implicit-imports <output.swift> [--if-importable] [--manifest <file>] [<file.gikh|dir>...]
//
// - No `.gikh` argument: the two lines of BG §16.1 item 3, as before (the locked check W07.2 and
//   scripts/examples/parity.sh use this form).
// - With the target's `.gikh` files (a directory is searched as `gikh target-facts` does): after those lines,
//   for every manifest row under `anchors:` whose group one of the files imports (the group's Yiddish module
//   name, a group that re-exports it, directly or not, or the umbrella): one `import <the group's compiled
//   wrapper module>` per group (in the order of the first such row), then, each after an empty line, the rows'
//   declarations in manifest order. A target that imports no such group gets exactly the two lines: no anchor,
//   no import of SwiftUI (the cli example).
// - `--if-importable` (the plugin passes it under Xcode, which does not tell a plugin whether the target links
//   the library): the `@_exported import` line stands between `#if canImport(<module>)` and `#endif`.
// - `--manifest <file>`: that manifest instead of the compiled one (for these tests; `gikh scan` has the option).
// - The first argument that is not an option is the output; the others are the files.
// - The output depends only on the manifest, the options and the set of imports: the same bytes for the files
//   in any order. Unknown options are refused with exit status 64.
// Expected texts: Tests/Fixtures/T0146/expected/. Subprocesses of the built `gikh`; the two `gikh compile`
// tests also run swiftc (about 5 seconds each).
//
// A wrong implementation could still pass: one that finds imports by a text search and is fooled by a comment
// or a string that looks like an import line (not in the fixtures); one whose plugin does not pass the files
// (Tests/Fixtures/T0155/check.sh covers the plugin).

import Foundation
import Testing
import GikhCore

@Suite struct T0155_1_ImplicitImportsCommand {

    static func work() throws -> URL { try W08R.temporaryDirectory("t0155-command") }

    // Control (passes before the change): the form the locked checks use.
    @Test func withoutFilesItWritesTheTwoLinesAsBefore() throws {
        let work = try Self.work()
        defer { try? FileManager.default.removeItem(at: work) }
        #expect(try T0146.implicitImports(["_GikhImplicitImports.swift"], in: work) == (try T0146.text("expected/none.swift")))
        #expect(try T0146.text("expected/none.swift").split(separator: "\n").count == 2)
    }

    @Test(arguments: ["imports/none.gikh", "imports/foundation.gikh"])
    func aTargetThatImportsNoAffectedGroupGetsTheTwoLinesOnly(_ file: String) throws {
        let work = try Self.work()
        defer { try? FileManager.default.removeItem(at: work) }
        let text = try T0146.implicitImports(["_GikhImplicitImports.swift", T0146.path(file)], in: work)
        #expect(text == (try T0146.text("expected/none.swift")), "\(text)")
    }

    /// Directly, through a group that re-exports SwiftUI (Charts), and through the umbrella.
    @Test(arguments: ["imports/swiftui.gikh", "imports/charts.gikh", "imports/umbrella.gikh"])
    func aTargetThatImportsSwiftUIsGroupGetsItsAnchors(_ file: String) throws {
        let work = try Self.work()
        defer { try? FileManager.default.removeItem(at: work) }
        let text = try T0146.implicitImports(["_GikhImplicitImports.swift", T0146.path(file)], in: work)
        #expect(text == (try T0146.text("expected/swiftui.swift")), "\(text)")
    }

    @Test func theAnchorsAreInternalAndAddNoFrameworkImport() throws {
        let text = try T0146.text("expected/swiftui.swift")
        #expect(text.components(separatedBy: "func _gikh_anchor_").count - 1 == 2)
        for word in ["private", "public", "@_transparent", "@inline", "import SwiftUI"] {
            #expect(!text.contains(word), "the expected text holds \(word)")
        }
        #expect(!text.contains("\"") && !text.contains("\\"), "no line of a declaration holds a quote or a backslash")
    }

    @Test func theOutputIsTheSameForTheFilesInAnyOrderAndForADirectory() throws {
        let work = try Self.work()
        defer { try? FileManager.default.removeItem(at: work) }
        let a = T0146.path("imports/foundation.gikh"), b = T0146.path("imports/swiftui.gikh"), c = T0146.path("imports/charts.gikh")
        let expected = try T0146.text("expected/swiftui.swift")
        #expect(try T0146.implicitImports(["1.swift", a, b, c], output: "1.swift", in: work) == expected)
        #expect(try T0146.implicitImports(["2.swift", c, b, a, b], output: "2.swift", in: work) == expected)
        #expect(try T0146.implicitImports(["3.swift", T0146.path("imports")], output: "3.swift", in: work) == expected)
    }

    @Test func ifImportableMakesTheImplicitImportConditional() throws {
        let work = try Self.work()
        defer { try? FileManager.default.removeItem(at: work) }
        #expect(try T0146.implicitImports(["--if-importable", ".GikhImplicitImports.swift"], output: ".GikhImplicitImports.swift", in: work)
            == (try T0146.text("expected/none-if-importable.swift")))
        #expect(try T0146.implicitImports(
            ["--if-importable", ".GikhImplicitImports.swift", T0146.path("imports/swiftui.gikh")], output: ".GikhImplicitImports.swift", in: work)
            == (try T0146.text("expected/swiftui-if-importable.swift")))
        #expect(try T0146.text("expected/none-if-importable.swift").split(separator: "\n").count == 4)
    }

    /// Another manifest: the Kit fixture's, which has no Swift group (so no `@_exported import`) and two anchors.
    @Test func withTheFixtureManifestItWritesTheFixturesAnchors() throws {
        let work = try Self.work()
        defer { try? FileManager.default.removeItem(at: work) }
        let manifest = ["--manifest", T0146.path("expected/kit-manifest.yaml")]
        #expect(try T0146.implicitImports(["k.swift"] + manifest + [T0146.path("imports/kit.gikh")], output: "k.swift", in: work)
            == (try T0146.text("expected/kit.swift")))
        // The fixture manifest has no group named by this file.
        #expect(try T0146.implicitImports(["n.swift"] + manifest + [T0146.path("imports/foundation.gikh")], output: "n.swift", in: work)
            == "// GENERATED by gikh. Do not edit.\n")
    }

    @Test func anUnknownOptionIsRefused() throws {
        let work = try Self.work()
        defer { try? FileManager.default.removeItem(at: work) }
        let result = try T0146.gikh(["implicit-imports", "x.swift", "--anchors"], in: work)
        #expect(result.status == 64, "\(result)")
        #expect(!FileManager.default.fileExists(atPath: work.appending(path: "x.swift").path))
        let missing = try T0146.gikh(["implicit-imports", "x.swift", work.appending(path: "no-such.gikh").path], in: work)
        #expect(missing.status == 1 && missing.standardError.contains("no-such.gikh"), "\(missing)")
    }

    // Control (passes before the change): `gikh compile` of one file without an import that uses a Yiddish
    // standard name.
    @Test func compileOfAFileWithoutAnImportStillWorks() throws {
        guard try T0146_2_AnchorsLink.library() != nil else { return }
        let work = try Self.work()
        defer { try? FileManager.default.removeItem(at: work) }
        let result = try T0146.gikh(["compile", T0146.path("imports/none.gikh"), "-o", "program"], in: work)
        #expect(result.status == 0, "\(result)")
        let run = try W08R.run(work.appending(path: "program"), [], in: work)
        #expect(run.status == 0 && run.standardOutput == "a\n", "\(run)")
    }

    /// `gikh compile` adds the same anchors: one file that calls the wrappers of `tag` and `task` links (with
    /// and without optimization) and prints the English program's types.
    @Test(arguments: [[], ["--", "-O"]])
    func compileOfAFileThatCallsTheAffectedWrappersLinks(_ swiftcArguments: [String]) throws {
        guard try T0146_2_AnchorsLink.library() != nil else { return }
        let work = try Self.work()
        defer { try? FileManager.default.removeItem(at: work) }
        let fixture = T0146.fixturesDirectory.appending(path: "../T0155/anchors").standardizedFileURL
        let result = try T0146.gikh(["compile", fixture.appending(path: "Sources/views/main.gikh").path, "-o", "program"] + swiftcArguments, in: work)
        guard result.status == 0 else {
            Issue.record("gikh compile failed:\n\(T0146.demangled(result.standardError))")
            return
        }
        let run = try W08R.run(work.appending(path: "program"), [], in: work)
        let expected = String(decoding: try Data(contentsOf: fixture.appending(path: "expected-output.txt")), as: UTF8.self)
        #expect(run.status == 0 && run.standardOutput == expected, "\(run)")
    }
}
