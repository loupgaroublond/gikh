// Task 0138 (plan P3, Q13): Darwin's `sin(Double)`. Measured (evidence/W07/gen2-tests-report.md §2.1): the
// function the apps call is a Swift function of the SDK's overlay module `_DarwinFoundation1`
// (`usr/lib/swift/_DarwinFoundation1.swiftmodule`), built with `-module-abi-name Darwin`, so the index names it
// `s:6Darwin3sinyS2dF`. `gikh scan` takes the module name from the USR, extracts the symbol graph of `Darwin`,
// which does not list it, and reports `? sin(_:) unresolved`; the graph of `_DarwinFoundation1` lists that very
// USR. The fix is configuration and selection, no new rule: the overlay module joins the Foundation group
// (`modules: [Foundation, CoreFoundation, _DarwinFoundation1]`, with its interface), and
// `{namespace: Foundation, english: "sin(_:)"}` is selected.
//
// These tests pin, on a fixture, that the generator and the scan then do the right thing. They PASS at the head:
// they are guards for the two behaviours the fix relies on. Fixture: Tests/Fixtures/T0138/overlay/ (`Base` with
// its overlay `_BaseOverlay`, ABI name `Base`; `Graphics`, a later group that declares the same function for its
// own type, as CoreGraphics declares `sin(CGFloat)`).

import Testing
import GikhCore

@Suite struct T0138_2_OverlayModule {

    static func generation() throws -> BibliotekGeneration { try GenFixture.t0138.generate("overlay") }

    @Test func theOverlaysFunctionIsAnEntryOfItsGroup() throws {
        #expect(
            GenFixture.entryRows(try Self.generation().manifest) == [
                GenFixture.entryRow("Base", "Thing", "\u{05F4}זאך", "type"),
                GenFixture.entryRow("Base", "wave(_:)", "כוואליע(_:)", "func"),
                GenFixture.entryRow("Graphics", "Fine", "\u{05F4}פיין", "type"),
                GenFixture.entryRow("Graphics", "wave(_:)", "כוואליע(_:)", "func"),
            ])
    }

    @Test func bothOverloadsAreWrappedInTheGroupsModuleAndForwardThroughTheOverlaysRealName() throws {
        let generation = try Self.generation()
        let file = try GenFixture.file(generation, containing: "_BaseOverlay::wave")
        #expect(scalars(file.path) == scalars("\u{05F4}באזע/\u{05F4}באזע.swift"), "\(fp(file.path))")
        // The module name written is the one a program can import, never the ABI name.
        #expect(W07Review.count("@_exported import _BaseOverlay\n", in: file.text) == 1)
        let blocks = W07Review.declarationBlocks(file.text).filter { W07Review.count("כוואליע", in: $0) > 0 }
        #expect(
            blocks == [
                """
                @available(macOS 10.9, *)
                @_transparent public func כוואליע(_ x: Swift::Float) -> Swift::Float {
                    _BaseOverlay::wave(x)
                }
                """,
                """
                @available(macOS 10.9, *)
                @_transparent public func כוואליע(_ x: Swift::Double) -> Swift::Double {
                    _BaseOverlay::wave(x)
                }
                """,
            ], "\(blocks)")
    }

    @Test func theLaterGroupsOwnOverloadStaysInItsOwnModule() throws {
        let generation = try Self.generation()
        let file = try GenFixture.file(generation, containing: "Graphics::wave")
        #expect(scalars(file.path) == scalars("\u{05F4}גראפיק/\u{05F4}גראפיק.swift"), "\(fp(file.path))")
        #expect(W07Review.count("_BaseOverlay", in: file.text) == 0)
        #expect(W07Review.count("func כוואליע(", in: file.text) == 1)
    }

    // MARK: The scan (docs/tooling.md §3.3)

    /// The symbol graph of the overlay module: `module.name` is the real name, the USR carries the ABI name.
    static let overlayGraph = """
        {"module": {"name": "_BaseOverlay"}, "relationships": [], "symbols": [
          {"identifier": {"interfaceLanguage": "swift", "precise": "s:4Base4waveyS2dF"},
           "kind": {"identifier": "swift.func"}, "pathComponents": ["wave(_:)"]}
        ]}
        """

    static func use() -> IndexOccurrence {
        IndexOccurrence(
            module: "App", file: "Sources/App/main.swift", line: 3, column: 9, roles: [.reference, .call], kind: 12,
            subkind: 0, name: "wave(_:)", usr: "s:4Base4waveyS2dF", relations: [])
    }

    @Test func aUseIsResolvedIntoTheGroupWhenTheOverlaysGraphIsInTheTable() throws {
        let table = try SymbolGraphTable(graphs: [SourceText(text: Self.overlayGraph, file: "_BaseOverlay.symbols.json")])
        let symbols = IndexResolution.resolve(
            occurrences: [Self.use()], isProjectFile: { !$0.hasPrefix("/") }, excludedUSRs: [], table: table,
            config: try GenFixture.t0138.config("overlay"))
        #expect(symbols.count == 1)
        guard let symbol = symbols.first else { return }
        #expect(!symbol.unresolved)
        #expect(symbol.group == "Base" && symbol.module == "_BaseOverlay", "\(String(describing: symbol.group)) \(symbol.module)")
        #expect(symbol.namespace.path == "Base" && symbol.english.text == "wave(_:)" && symbol.kind == .function)
    }

    @Test func theUSRAloneNamesTheWrongModuleToExtract() throws {
        // Why the scan reported it unresolved: step 3c asks for the module the USR is mangled with, the ABI name.
        // With the overlay in a group, its graph is in the first table and nothing is asked for.
        let empty = try SymbolGraphTable(graphs: [])
        let asked = IndexResolution.modulesToExtract(
            occurrences: [Self.use()], isProjectFile: { !$0.hasPrefix("/") }, excludedUSRs: [], table: empty, known: ["App"])
        #expect(asked == ["Base"], "\(asked)")
        let table = try SymbolGraphTable(graphs: [SourceText(text: Self.overlayGraph, file: "_BaseOverlay.symbols.json")])
        let none = IndexResolution.modulesToExtract(
            occurrences: [Self.use()], isProjectFile: { !$0.hasPrefix("/") }, excludedUSRs: [], table: table, known: ["App"])
        #expect(none.isEmpty, "\(none)")
    }
}
