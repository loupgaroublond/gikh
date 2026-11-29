// W07.2 (names): compiled module names (D-0022), the manifest's modules and umbrella, and a group
// name that does not translate.
// Plan: docs/w07-test-plan.md section 4.1. Fixtures: Tests/Fixtures/W07/ (standard run).

import Testing
import GikhCore

@Suite struct W07_2_ModuleNames {

    struct NameCase: Sendable, CustomTestStringConvertible {
        let target: String
        let compiled: String
        var testDescription: String { "\(hexScalars(target)) -> \(hexScalars(compiled))" }
    }

    static let nameCases: [NameCase] = [
        NameCase(target: "\u{05F4}יסוד", compiled: "_יסוד"),
        NameCase(target: "\u{05F4}קיט", compiled: "_קיט"),
        NameCase(target: "\u{05F4}סוויפט\u{05BE}ו\u{05F4}י", compiled: "_סוויפט_ו_י"),
        NameCase(target: "ביבליאטעק", compiled: "ביבליאטעק"),
        NameCase(
            target: "\u{05F4}\u{05E4}\u{05BC}\u{05E4}\u{05BF}\u{05D0}\u{05B7}\u{05D1}\u{05BC}\u{05D9}\u{05B4}\u{05E9}\u{05C2}\u{05BE}טעסט",
            compiled: "_\u{05E4}\u{05BC}\u{05E4}\u{05BF}\u{05D0}\u{05B7}\u{05D1}\u{05BC}\u{05D9}\u{05B4}\u{05E9}\u{05C2}_טעסט"),
        NameCase(target: "Kit", compiled: "Kit"),
        NameCase(target: "9א", compiled: "_9א"),
    ]

    @Test(arguments: nameCases)
    func compiledModuleNameReplacesExactlyTheNonIdentifierScalars(_ c: NameCase) {
        expectScalars(BibliotekGenerator.compiledModuleName(ofTarget: c.target), c.compiled, "compiled name")
    }

    @Test func theStandardRunsManifestHasTheKitModuleAndTheUmbrella() throws {
        let manifest = try W07.generate().manifest
        let expected = WrapperModule(english: "Kit", yiddish: "\u{05F4}קיט", compiled: "_קיט", reexports: [])
        #expect(manifest.modules.map { fp($0) } == [fp(expected)], "modules")
        expectScalars(manifest.umbrella, "ביבליאטעק", "umbrella")
    }

    @Test func aGroupNameWithNoLexiconWordFailsGeneration() throws {
        let text = try W07.replacingLine(
            "  - {english: Kit, modules: [Kit], reexports: []}",
            with: ["  - {english: Kot, modules: [Kit], reexports: []}"], in: try W07.configText())
        let config = try W07.config(text)
        expectBibliotekError(.moduleNameUntranslatable(group: "Kot", words: ["kot"])) {
            try W07.generate(config: config)
        }
    }
}
