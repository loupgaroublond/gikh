// W07 loaders: the configuration, the selection and the manifest (not a criterion of their own;
// every other W07 suite depends on them).
// Plan: docs/w07-test-plan.md section 2. Fixtures: Tests/Fixtures/W07/{config,selection}.yaml,
// expected/manifest.yaml. Yiddish is compared by scalars, texts by UTF-8 bytes.

import Testing
import GikhCore

@Suite struct W07_0_Loaders {

    // MARK: config.yaml

    @Test func theFixtureConfigurationLoads() throws {
        let config = try W07.config()
        #expect(
            config.groups.map { fp($0) } == [fp(WrapperGroup(english: "Kit", modules: ["Kit"], reexports: []))],
            "groups")
        #expect(
            config.interfaces.map { fp($0) }
                == [fp(InterfaceLocation(module: "Kit", source: .file(path: "Kit.swiftinterface")))],
            "interfaces")
        expectScalars(config.umbrella, "ביבליאטעק", "umbrella")
        #expect(scalars(config.deploymentTarget) == scalars("27.0"), "deploymentTarget")
        let tasks: [FallbackClass: String] = [
            .requirement: "0901", .override: "0902", .enumCasePattern: "0903", .variadic: "0904",
            .untranslated: "0905", .unsupported: "0906",
        ]
        #expect(fp(config.fallbackTasks) == fp(tasks), "fallbackTasks")
        #expect(config.fallbackTasks.count == 6, "fallbackTasks count")
    }

    @Test func aSecondGroupWithTheSameModuleIsRejected() throws {
        let text = try W07.insertingLines(
            ["  - {english: Kat, modules: [Kit], reexports: []}"], after: 5, in: try W07.configText())
        expectBibliotekError(.moduleInTwoGroups(module: "Kit", first: "Kit", second: "Kat")) {
            try W07.config(text)
        }
    }

    @Test func aGroupReexportingItselfIsRejected() throws {
        let text = try W07.replacingLine(
            "  - {english: Kit, modules: [Kit], reexports: []}",
            with: ["  - {english: Kit, modules: [Kit], reexports: [Kit]}"], in: try W07.configText())
        expectBibliotekError(.unknownReexport(group: "Kit", reexport: "Kit")) { try W07.config(text) }
    }

    @Test func aTaskIdThatIsNotFourDigitsIsRejected() throws {
        let text = try W07.replacingLine(
            "  - {class: requirement, task: \"0901\"}",
            with: ["  - {class: requirement, task: \"12\"}"], in: try W07.configText())
        expectBibliotekError(
            .invalidValue(Loc(file: "config.yaml", line: 9), key: "task", problem: "not a task id")
        ) { try W07.config(text) }
    }

    // MARK: selection.yaml

    @Test func theFixtureSelectionLoadsInFileOrder() throws {
        let selection = try W07.selection()
        #expect(selection.count == 22, "symbol count")
        let expected = try W07.selectedPairs.enumerated().map { index, pair in
            SelectedSymbol(
                namespace: Namespace(pair.0), english: try W07.sig(pair.1),
                location: Loc(file: "selection.yaml", line: index + 3), senses: W07.selectedSenses(index))
        }
        #expect(selection.map { fp($0) } == expected.map { fp($0) })
        let first = SelectedSymbol(
            namespace: Namespace("Kit.Store"), english: Signature(baseName: "load", argumentLabels: []),
            location: Loc(file: "selection.yaml", line: 3))
        #expect(selection.first.map { fp($0) } == fp(first), "first symbol")
        let last = SelectedSymbol(
            namespace: Namespace("Kit"), english: try W07.sig("log(_:)"),
            location: Loc(file: "selection.yaml", line: 24))
        #expect(selection.last.map { fp($0) } == fp(last), "last symbol")
    }

    // MARK: senses (amendment 1)

    @Test func onlyItemNineOfTheFixtureSelectionChoosesASense() throws {
        let selection = try W07.selection()
        #expect(selection.count == 22)
        for (index, symbol) in selection.enumerated() {
            #expect(fp(symbol.senses) == fp(W07.selectedSenses(index)), "item \(index + 1) (line \(index + 3))")
        }
        if selection.count > 8 {
            #expect(fp(selection[8].senses) == fp(["reset": "restore"]), "line 11")
            #expect(selection[8].location.line == 11, "item 9 is on line 11")
        }
    }

    @Test func sensesAreParsedAsAMappingOfWordsToSenseTags() throws {
        func load(_ item: String) throws -> [SelectedSymbol] {
            try BibliotekSelection.load(SourceText(text: "format: 1\nsymbols:\n" + item + "\n", file: "t.yaml"))
        }
        let two = try load("  - {namespace: Kit, english: a, senses: {set: collection, URL: web}}")
        #expect(two.count == 1)
        #expect(two.map { fp($0.senses) } == [fp(["set": "collection", "URL": "web"])], "two senses")
        let none = try load("  - {namespace: Kit, english: a, senses: {}}")
        #expect(none.count == 1)
        #expect(none.map { fp($0.senses) } == [fp([String: String]())], "empty senses")
    }

    @Test func senseErrorsAreThrownAtTheItemsLine() {
        func load(_ item: String) throws -> [SelectedSymbol] {
            try BibliotekSelection.load(SourceText(text: "format: 1\nsymbols:\n" + item + "\n", file: "t.yaml"))
        }
        let at3 = Loc(file: "t.yaml", line: 3)
        expectBibliotekError(.malformed(at3, key: "senses", expected: "mapping"), "list") {
            try load("  - {namespace: Kit, english: a, senses: [set]}")
        }
        expectBibliotekError(.invalidValue(at3, key: "senses", problem: "not an English word"), "Set") {
            try load("  - {namespace: Kit, english: a, senses: {Set: collection}}")
        }
        expectBibliotekError(.invalidValue(at3, key: "senses", problem: "empty"), "empty tag") {
            try load("  - {namespace: Kit, english: a, senses: {set: \"\"}}")
        }
        expectBibliotekError(.unknownKey(at3, key: "extra"), "extra key next to the allowed ones") {
            try load("  - {namespace: Kit, english: a, extra: 1}")
        }
    }

    @Test func selectionErrorsAreThrownWithTheirLocations() throws {
        func load(_ text: String) throws -> [SelectedSymbol] {
            try BibliotekSelection.load(SourceText(text: text, file: "t.yaml"))
        }
        expectBibliotekError(.unsupportedFormat(file: "t.yaml", found: "2"), "format 2") {
            try load("format: 2\nsymbols: []\n")
        }
        expectBibliotekError(.unknownKey(Loc(file: "t.yaml", line: 3), key: "extra"), "extra key") {
            try load("format: 1\nsymbols: []\nextra: 1\n")
        }
        expectBibliotekError(.missingKey(Loc(file: "t.yaml", line: 1), key: "symbols"), "no symbols") {
            try load("format: 1\n")
        }
        expectBibliotekError(
            .invalidValue(Loc(file: "t.yaml", line: 3), key: "namespace", problem: "not a namespace"), "#x"
        ) { try load("format: 1\nsymbols:\n  - {namespace: \"#x\", english: a}\n") }
        expectBibliotekError(
            .invalidValue(Loc(file: "t.yaml", line: 3), key: "english", problem: "not a signature"), "a(b"
        ) { try load("format: 1\nsymbols:\n  - {namespace: Kit, english: \"a(b\"}\n") }
        expectBibliotekError(
            .selectedTwice(
                namespace: Namespace("Kit"), english: try W07.sig("a"), first: Loc(file: "t.yaml", line: 3),
                second: Loc(file: "t.yaml", line: 4)), "twice"
        ) { try load("format: 1\nsymbols:\n  - {namespace: Kit, english: a}\n  - {namespace: Kit, english: a}\n") }
    }

    // MARK: manifest.yaml

    @Test func theExpectedManifestLoadsAndRoundTripsByteForByte() throws {
        let text = try W07.expectedManifestText()
        let manifest = try W07.expectedManifest()
        expectW07Bytes(manifest.text, text, "manifest text after load")
        #expect(manifest.modules.count == 1, "modules")
        #expect(manifest.entries.count == 18, "entries")
        #expect(manifest.unwrapped.count == 4, "unwrapped")
        expectScalars(manifest.sdkVersion, "fixture", "sdkVersion")
        #expect(manifest.inputs.map { fp($0) } == [fp("Kit.swiftinterface")], "inputs")
        expectScalars(manifest.umbrella, "ביבליאטעק", "umbrella")
    }
}
