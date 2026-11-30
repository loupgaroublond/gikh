// Shared helpers for the task 0120 tests (the 0104 review's findings F1–F4, D-0080): B→C's
// `variadic`, `override` and `enum-case-pattern` rules with the names the whole target declares,
// and the qualified call `״גיך.דרוקן(…)`. Report and rules: evidence/W09/btoc-tests-report.md §7.
//
// Fixtures: Tests/Fixtures/T0120/ (T0104's fixture manifest plus a `Swift` group, Yiddish
// `״גיך`, compiled `_גיך`, and its variadic `print(_:separator:terminator:)`). The keyword table
// and the Mode C helpers are T0104's. Every word is a placeholder.

import Foundation
import Testing
import GikhCore

enum T0120 {
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/T0120")
        .standardizedFileURL

    static func text(_ relative: String) throws -> String {
        let data = try Data(contentsOf: fixturesDirectory.appending(path: relative))
        guard let text = String(data: data, encoding: .utf8) else {
            throw T0104Failure("\(relative) is not valid UTF-8")
        }
        return text
    }

    static func manifest() throws -> BibliotekManifest {
        try BibliotekManifest.load(SourceText(text: try text("manifest.yaml"), file: "manifest.yaml"))
    }

    /// The variadic table as the CLI would compute it from the fixture manifest: `print` and
    /// T0104's `log`.
    static func variadics() throws -> [DictionaryEntry] {
        [
            try plainEntry(.bibliotek, "Swift", "print(_:separator:terminator:)", "דרוקן(_:אפטיילער:ענדצייכן:)"),
            try plainEntry(.bibliotek, "Kit", "log(_:separator:)", "לאג(_:טיילער:)"),
        ]
    }

    static func dictionaries() throws -> ModeCDictionaries {
        ModeCDictionaries(
            keywords: try T0104.keywords(), fallbacks: try FallbackTable(entries: []),
            bibliotek: try manifest(), variadics: try variadics())
    }

    static func transpile(_ modeB: String, dictionaries: ModeCDictionaries? = nil) throws -> ModeCFile {
        try T0104.transpile(modeB, dictionaries: try dictionaries ?? T0120.dictionaries())
    }

    /// The map's `module` and `fallback` entries, as T0104 renders rows, with the kind in front.
    static func rewrittenRows(_ file: ModeCFile) -> [String] {
        file.sourceMap.entries.filter { $0.kind == .fallback || $0.kind == .module }.map {
            "\($0.kind.rawValue) \($0.swiftLine):\($0.swiftColumn) \($0.gikhLine):\($0.gikhColumn) \(fp($0.swiftText)) \(fp($0.gikhText))"
        }
    }

    static func row(
        _ kind: SourceMapEntryKind, _ swiftLine: Int, _ swiftColumn: Int, _ gikhLine: Int, _ gikhColumn: Int,
        _ swift: String, _ gikh: String
    ) -> String {
        "\(kind.rawValue) \(T0104.row(swiftLine, swiftColumn, gikhLine, gikhColumn, swift, gikh))"
    }
}
