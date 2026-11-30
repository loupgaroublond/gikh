// HELD (task 0108): needs `WrapperModule.languageMode: Int` and
// `WrapperModule.init(english:yiddish:compiled:reexports:languageMode: Int = 6)` (D-0061 item 1), which do not
// exist yet. To activate once they do:
//   cp Tests/Fixtures/W07/review2/held/W07_9_LanguageModeAPI.swift.txt Tests/GikhCoreTests/W07_9_LanguageModeAPI.swift
// and lock it together with the fix (`swift test --filter '\.W07_9_'` then runs it).

import Testing
import GikhCore

@Suite struct W07_9_LanguageModeAPI {

    @Test(arguments: [
        ("mode/five", 5), ("mode/swiftversion", 5), ("mode/mixed", 5), ("mode/clang", 5), ("mode/six", 6), ("mode/none", 6),
    ])
    func theWrapperModuleCarriesItsLanguageMode(_ directory: String, _ mode: Int) throws {
        let manifest = try W07Review2.generate(directory).manifest
        #expect(manifest.modules.map(\.languageMode) == [mode], "\(directory)")
        let loaded = try BibliotekManifest.load(SourceText(text: manifest.text, file: "manifest.yaml"))
        #expect(loaded.modules.map(\.languageMode) == [mode], "\(directory): after load")
    }

    @Test func theDefaultIsSixAndAModeOtherThanSixIsWritten() {
        let six = WrapperModule(english: "Kit", yiddish: "\u{05F4}קיט", compiled: "_קיט", reexports: [])
        #expect(six.languageMode == 6)
        let five = WrapperModule(english: "Kit", yiddish: "\u{05F4}קיט", compiled: "_קיט", reexports: [], languageMode: 5)
        let manifest = BibliotekManifest(
            sdkVersion: "fixture", inputs: [], modules: [five], umbrella: "ביבליאטעק", fallbackTasks: [:], entries: [],
            unwrapped: [])
        #expect(manifest.text.contains("reexports: [], languageMode: 5}"))
    }
}
