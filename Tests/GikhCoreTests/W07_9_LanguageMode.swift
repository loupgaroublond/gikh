// Task 0108, D-0061 item 1: a wrapper module is built in the language mode of the framework interfaces it
// wraps, and the manifest carries that mode so that Package.swift (and W07.2) can set it per target.
//
// The rule tested: a group's language mode is the lowest `-language-mode N` (or the older `-swift-version
// N`, major version) on the `// swift-module-flags:` line of the interfaces read for it; an interface without
// such a line (a Clang part as `swift-synthesize-interface` prints it) states none and does not count; with
// none stated the mode is 6, the root package's own (swift-tools-version 6.4).
//
// Assumed API (new; the test code below uses only the manifest TEXT, so it compiles today):
//   * `WrapperModule.languageMode: Int` (default 6) and `WrapperModule.init(english:yiddish:compiled:reexports:
//     languageMode: Int = 6)`;
//   * the manifest's module item gains `, languageMode: N` after `reexports: [...]` WHEN N IS NOT 6, so the
//     locked manifests of the Kit and pile fixtures (both mode 6) stay byte-identical; `BibliotekManifest.load`
//     reads it back.
// The tests that use the property directly are held in
// Tests/Fixtures/W07/review2/held/W07_9_LanguageModeAPI.swift.txt.
// Fixtures: Tests/Fixtures/W07/review2/mode/ (real swiftc 6.4.2 interfaces of Kit.swift and Cell.swift with
// -language-mode 5 and 6; `swiftversion/` and `none/` and `clang/Cell.swiftinterface` edited by hand, as their
// config comments say).

import Testing
import GikhCore

@Suite struct W07_9_LanguageMode {

    struct Case: Sendable, CustomTestStringConvertible {
        let directory: String
        let mode: Int?  // nil: no languageMode key (mode 6)
        var testDescription: String { "\(directory) -> \(mode.map(String.init) ?? "6, no key")" }
    }

    static let cases: [Case] = [
        Case(directory: "mode/five", mode: 5),
        Case(directory: "mode/swiftversion", mode: 5),
        Case(directory: "mode/mixed", mode: 5),  // 6 and 5: the lowest
        Case(directory: "mode/clang", mode: 5),  // 5 and a part with no flags line
        Case(directory: "mode/six", mode: nil),
        Case(directory: "mode/none", mode: nil),  // no flags line at all
    ]

    @Test(arguments: cases)
    func theManifestRecordsTheModulesLanguageMode(_ c: Case) throws {
        let manifest = try W07Review2.generate(c.directory).manifest
        let line = "  - {english: \"Kit\", yiddish: \"\u{05F4}קיט\", compiled: \"_קיט\", reexports: []"
            + (c.mode.map { ", languageMode: \($0)" } ?? "") + "}"
        let lines = W07.lines(manifest.text)
        #expect(lines.filter { scalars($0) == scalars(line) }.count == 1, "\(c.directory): expected \(fp(line))")
        #expect(
            lines.filter { scalars($0).starts(with: scalars("  - {english: \"Kit\"")) }.count == 1, "one module line")
    }

    @Test(arguments: cases)
    func theManifestWithItsLanguageModeRoundTrips(_ c: Case) throws {
        let manifest = try W07Review2.generate(c.directory).manifest
        let loaded = try BibliotekManifest.load(SourceText(text: manifest.text, file: "manifest.yaml"))
        expectW07Bytes(loaded.text, manifest.text, c.directory)
    }
}
