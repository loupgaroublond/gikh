// Task 0222 (report: evidence/W10/0222-report.md): what the viewer's harness, Examples/viewer/Harness/main.gikh,
// needs of the generator and of the library to build with `gikh compile`.
//
// 1. An accessor marked deprecated or unavailable is not forwarded. `CommandLine.arguments` has a `get` and a
//    deprecated `set` (`@available(*, deprecated, …) @available(swift, obsoleted: 6.0) set`); a wrapper that
//    forwards that `set` calls the deprecated setter and the library fails to build under -warnings-as-errors.
//    The wrapper of such a property has `get` only. Fixture: Tests/Fixtures/T0222/ (no SDK, no subprocess).
// 2. An interface item of bibliotek/config.yaml may name one Clang submodule (`submodule:`, with `clang: true`
//    only). `exit(_:)` is declared in the explicit submodule `_DarwinFoundation3._stdlib`, which
//    `swift-synthesize-interface -include-submodules` of the whole module never prints.
// 3. The real library has each symbol the harness uses, under exactly the Yiddish name main.gikh writes (the
//    names A→B wrote when the viewer was converted). Green only after the library is regenerated.
//
// RED at the head: (1) the wrapper has `set` and `_modify`; (2) `submodule` is an unknown key; (3) the entries are
// missing. The controls pass at the head.

import Foundation
import Testing
import GikhCore

@Suite struct T0222_1_HarnessLibrary {

    static let fixture = GenFixture(area: "T0222")

    static func block(_ generation: BibliotekGeneration, _ english: String, isStatic: Bool) throws -> String {
        let access = (isStatic ? "Self." : "self.") + english
        let blocks = GenFixture.blocks(generation, containing: access)
        guard blocks.count == 1 else {
            throw GenFixtureFailure("\(blocks.count) wrapper blocks reach \(access): \(blocks)")
        }
        return blocks[0]
    }

    // MARK: 1. Accessors marked deprecated or unavailable

    @Test(arguments: [
        ("arguments", true),  // `@available(*, deprecated, …)` and `@available(swift, obsoleted: 6.0)`
        ("bound", false),  // `@available(*, unavailable)`
        ("width", false),  // `@available(macOS, deprecated: 10.0)`, before the deployment target 27.0
    ])
    func aDeprecatedOrUnavailableSetterIsNotForwarded(_ english: String, _ isStatic: Bool) throws {
        let generation = try Self.fixture.generate("kit")
        let text = try Self.block(generation, english, isStatic: isStatic)
        let access = (isStatic ? "Self." : "self.") + english
        #expect(W07Review.count("get {", in: text) == 1, "\(text)")
        #expect(W07Review.count("set {", in: text) == 0, "\(text)")
        #expect(W07Review.count("_modify", in: text) == 0, "\(text)")
        #expect(W07Review.count("\(access) = newValue", in: text) == 0, "\(text)")
        // The property itself is wrapped.
        #expect(GenFixture.entryRows(generation.manifest, namespace: "Kit.Line").contains { $0.hasPrefix("Kit.Line \(english) -> ") })
    }

    @Test(arguments: [
        ("items", true),  // control: an ordinary setter
        ("depth", false),  // control: `@available(macOS, deprecated: 99.0)`, after the deployment target
    ])
    func anAvailableSetterIsStillForwarded(_ english: String, _ isStatic: Bool) throws {
        let generation = try Self.fixture.generate("kit")
        let text = try Self.block(generation, english, isStatic: isStatic)
        let access = (isStatic ? "Self." : "self.") + english
        #expect(W07Review.count("\(access) = newValue", in: text) == 1, "\(text)")
        #expect(W07Review.count("yield &\(access)", in: text) == 1, "\(text)")
    }

    // MARK: 2. `submodule:` in bibliotek/config.yaml

    static func config(_ interfaces: String) throws -> BibliotekConfig {
        let text = """
            format: 1
            deploymentTarget: "27.0"
            umbrella: ביבליאטעק
            groups:
              - {english: Kit, modules: [Kit], reexports: []}
            interfaces:
            \(interfaces)
            fallbackTasks:
              - {class: requirement, task: "0901"}
            """
        return try BibliotekConfig.load(SourceText(text: text, file: "config.yaml"))
    }

    /// `InterfaceLocation.submodule`, read by reflection so that this file compiles before the property exists:
    /// `.some(nil)` for no submodule, `nil` when the property does not exist.
    static func submodule(_ location: InterfaceLocation?) -> String?? {
        guard let location, let child = Mirror(reflecting: location).children.first(where: { $0.label == "submodule" })
        else { return nil }
        return .some(child.value as? String)
    }

    @Test func aClangItemMayNameASubmodule() throws {
        let config = try Self.config("  - {module: Kit, clang: true, submodule: _stdlib}")
        #expect(config.interfaces.map(\.module) == ["Kit"])
        #expect(config.interfaces.map(\.source) == [.clangSynthesized])
        #expect(Self.submodule(config.interfaces.first) == .some("_stdlib"))
        let dotted = try Self.config("  - {module: Kit, clang: true, submodule: _stdlib.abort}")
        #expect(Self.submodule(dotted.interfaces.first) == .some("_stdlib.abort"))
    }

    @Test func withoutTheKeyThereIsNoSubmodule() throws {
        // Control: an item without the key is read as before.
        let config = try Self.config("  - {module: Kit, clang: true}\n  - {module: Kit, file: Kit.swiftinterface}")
        #expect(config.interfaces.map(\.source) == [.clangSynthesized, .file(path: "Kit.swiftinterface")])
        #expect(config.interfaces.allSatisfy { Self.submodule($0) != .some(.some("")) && (Self.submodule($0) ?? nil) == nil })
    }

    @Test(arguments: [
        "  - {module: Kit, sdk: Kit.swiftinterface, submodule: _stdlib}",
        "  - {module: Kit, file: Kit.swiftinterface, submodule: _stdlib}",
        "  - {module: Kit, clang: true, submodule: \"\"}",
        "  - {module: Kit, clang: true, submodule: _stdlib.}",
        "  - {module: Kit, clang: true, submodule: \"std lib\"}",
    ])
    func aSubmoduleIsRefusedWithoutClangOrWhenNotAnIdentifierPath(_ item: String) {
        #expect(throws: BibliotekError.self) { _ = try Self.config(item) }
    }

    // MARK: 3. The real library has the harness's symbols, under the names main.gikh writes

    static let harnessSymbols: [(namespace: String, english: String, yiddish: String)] = [
        ("Foundation", "exit(_:)", "יציאה(_:)"),
        ("Foundation.FileManager", "enumerator(at:includingPropertiesForKeys:options:errorHandler:)",
         "אױסרעכענער(בײַ:אַרײַנגערעכנט־אײגנשאַפֿטן־פֿאַר־שליסלען:אָפּציעס:טעות־באַהאַנדלער:)"),
        ("Foundation.NSEnumerator", "allObjects", "אַלע־אָביעקטן"),
        ("Swift", "zip(_:_:)", "צונױפֿפּאָרן(_:_:)"),
        ("Swift.CommandLine", "arguments", "אַרגומענטן"),
        ("Swift.Range", "lowerBound", "נידעריקער־גרענעץ"),
        ("Swift.Range", "upperBound", "אױבערשט־גרענעץ"),
        ("Swift.Sequence", "allSatisfy(_:)", "אַלע־באַפֿרידיקן(_:)"),
        ("Swift.String", "init(contentsOfFile:encoding:)", "(אינהאַלטן־פֿונעם־טעקע:קאָדירונג:)"),
        ("Swift.String.UnicodeScalarView", "startIndex", "אָנהײבן־אינדעקס"),
        ("Swift.Substring", "unicodeScalars", "יוניקאָד־סקאַלאַרן"),
    ]

    @Test func theLibraryWrapsEachSymbolUnderTheHarnesssName() {
        let entries = CompiledBibliotek.manifest.entries
        for symbol in Self.harnessSymbols {
            let found = entries.filter {
                scalars($0.namespace.path) == scalars(symbol.namespace) && scalars($0.english.text) == scalars(symbol.english)
            }
            #expect(found.count == 1, "\(symbol.namespace) \(symbol.english): \(found.count) entries")
            #expect(found.first.map { scalars($0.yiddish.text) } == scalars(symbol.yiddish),
                    "\(symbol.namespace) \(symbol.english): \(found.map { fp($0.yiddish.text) }), expected \(fp(symbol.yiddish))")
        }
    }

    @Test func theWrapperOfCommandLineArgumentsOnlyReads() throws {
        let url = URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "../../Sources/\(CompiledBibliotek.manifest.umbrella)").standardizedFileURL
        let files = try FileManager.default.subpathsOfDirectory(atPath: url.path).filter { $0.hasSuffix(".swift") }.sorted()
        let blocks = try files.flatMap { W07Review.declarationBlocks(try String(contentsOf: url.appending(path: $0), encoding: .utf8)) }
            .filter { W07Review.count("Self.arguments", in: $0) > 0 }
        #expect(blocks.count == 1, "\(blocks)")
        #expect(blocks.allSatisfy { W07Review.count("set {", in: $0) == 0 && W07Review.count("_modify", in: $0) == 0 }, "\(blocks)")
    }

    @Test func stringFormatIsAVariadicFallback() {
        // `String(format:_:)` cannot be forwarded (a variadic argument list); B→C writes the English labels.
        let unwrapped = CompiledBibliotek.manifest.unwrapped.filter {
            $0.namespace.path == "Swift.String" && $0.english.text == "init(format:_:)"
        }
        #expect(unwrapped.map(\.reason.rawValue) == ["variadic"])
    }

    @Test func eachYiddishNameIsWrittenInTheHarness() throws {
        // The names above are those of the converted harness, not chosen by this test.
        let url = URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "../../Examples/viewer/Harness/main.gikh").standardizedFileURL
        let text = try String(contentsOf: url, encoding: .utf8)
        for symbol in Self.harnessSymbols {
            let parts = symbol.yiddish.split(separator: "(", omittingEmptySubsequences: false)
            let base = parts.first.map(String.init) ?? ""
            let labels = parts.dropFirst().first.map {
                $0.dropLast().split(separator: ":").map(String.init).filter { $0 != "_" }
            } ?? []
            // A defaulted label the harness leaves out (options:, errorHandler:) is not required.
            let written = labels.filter { text.contains($0 + ":") }
            #expect(base.isEmpty || text.contains(base), "\(fp(base)) is not in main.gikh")
            #expect(!labels.isEmpty ? !written.isEmpty : true, "no label of \(fp(symbol.yiddish)) is in main.gikh")
        }
    }
}
