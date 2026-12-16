// Task 0183 (D-0139): the twin through the tool, and what the decision removes from the repository.
//
// - `gikh to-hybrid --fallback-report` on a file with a twin: what the report shows. As prototyped (the
//   report's shape for a twin is the prototype's choice 3, not settled by a decision): ONE row per twin, class
//   `variadic`, task 0095, at the Mode B position after the declaration's closing brace, the `english` column
//   the whole twin, the `yiddish` column empty; the call's label is a row as before.
// - Mode C has one line per Mode B line (and the `#sourceLocation` line), the twin on the closing brace's.
// - `gikh verify` (B→C→B) finds no problem in a file with a twin, nor in one whose twin is the `#error`.
// - The rejected label `gikh_writeTheTypeNameBeforeInit…` is gone from `Sources/` and `docs/`. The locked
//   T0163 suites do not notice either way (their checks are `contains` on other text), so it is asserted here.
//
// Red at c5959250 but for `verifyFindsNoProblemInAFileWithATwin`'s first half, which is trivially true there.

import Foundation
import Testing

@Suite struct T0183_5_ToolAndRemovals {

    static let root: URL = URL(filePath: #filePath)
        .deletingLastPathComponent().appending(path: "../..").standardizedFileURL

    /// The fixture `self-init` (probe q01): lines 8 to 11 of `main.gikh` are an initializer
    /// `init(isStoredInMemoryOnly:)` in an extension of `ModelConfiguration`, line 5 the call `T.self.init(…)`.
    static let twin =
        "init(isStoredInMemoryOnly איז־געשפּײַכלערט־אין־זכּרון־בלױז: ״בול) { self.init(איז־געשפּײַכלערט־אין־זכּרון־בלױז: איז־געשפּײַכלערט־אין־זכּרון־בלױז) }"

    static func convert(_ name: String, in work: URL) throws -> (source: URL, output: URL, report: [[String]]) {
        let source = work.appending(path: "b")
        try FileManager.default.copyItem(at: T0183Programs.fixtures.appending(path: "\(name)/gikh"), to: source)
        let output = work.appending(path: "c")
        let report = work.appending(path: "report.tsv")
        let converted = try W08R.gikh(["to-hybrid", source.path, "-o", output.path, "--fallback-report", report.path], in: work)
        #expect(converted.status == 0, "\(converted)")
        let rows = String(decoding: try Data(contentsOf: report), as: UTF8.self).split(separator: "\n")
            .map { $0.split(separator: "\t", omittingEmptySubsequences: false).map(String.init) }
        return (source, output, rows)
    }

    @Test func theFallbackReportHasOneRowPerTwin() throws {
        let work = try W08R.temporaryDirectory("t0183")
        defer { try? FileManager.default.removeItem(at: work) }
        let (_, _, rows) = try Self.convert("self-init", in: work)
        #expect(rows.allSatisfy { $0.count == 7 && $0[0].hasSuffix("/b/main.gikh") }, "\(rows)")
        // line, column, class, task, english, yiddish; the three `print` rows are another rule's.
        let own = rows.map { Array($0.dropFirst()) }.filter { $0.count == 6 && $0[4] != "print" }
        #expect(
            own == [
                ["5", "42", "variadic", "0095", "isStoredInMemoryOnly", "איז־געשפּײַכלערט־אין־זכּרון־בלױז"],
                ["11", "8", "variadic", "0095", Self.twin, ""],
            ], "\(own)")
    }

    @Test func modeCHasTheTwinOnTheClosingBracesLineAndNoLineMore() throws {
        let work = try W08R.temporaryDirectory("t0183")
        defer { try? FileManager.default.removeItem(at: work) }
        let (source, output, _) = try Self.convert("self-init", in: work)
        let modeB = String(decoding: try Data(contentsOf: source.appending(path: "main.gikh")), as: UTF8.self)
        let modeC = String(decoding: try Data(contentsOf: output.appending(path: "main.swift")), as: UTF8.self)
        let lines = T0104.lines(modeC)
        #expect(lines.count == T0104.lines(modeB).count + 1)
        // Mode B line 8 is the declaration, line 11 its closing brace; Mode C has one line before.
        expectScalars(lines[8], "    init(איז־געשפּײַכלערט־אין־זכּרון־בלױז: ״בול) {", "the declaration, with its Yiddish label")
        expectScalars(lines[11], "    }; " + Self.twin, "the closing brace and the twin")
        expectScalars(lines[5], "_ = ״מאָדעל־קאָנפֿיגוראַציע.self.init(isStoredInMemoryOnly: true)", "the call")
    }

    @Test func verifyFindsNoProblemInAFileWithATwin() throws {
        let work = try W08R.temporaryDirectory("t0183")
        defer { try? FileManager.default.removeItem(at: work) }
        // A twin; the `#error` in a twin's place; twins with `inout`, `@autoclosure`, unnamed parameters;
        // three files.
        for name in ["self-init", "loud-own-variadic", "parameters", "alias-three-files"] {
            let source = work.appending(path: name)
            try FileManager.default.copyItem(at: T0183Programs.fixtures.appending(path: "\(name)/gikh"), to: source)
            // The file does get a twin (or the directive): the check below is about such a file.
            let converted = try W08R.gikh(["to-hybrid", source.path, "-o", work.appending(path: "c-\(name)").path], in: work)
            #expect(converted.status == 0, "\(converted)")
            let texts = try T0183Programs.files(work.appending(path: "c-\(name)"), ".swift")
                .map { String(decoding: try Data(contentsOf: URL(filePath: $0)), as: UTF8.self) }
            #expect(texts.contains { $0.contains("}; init(") || $0.contains("}; #error(\"gikh: ") }, "\(name) has no twin")
            let verified = try W08R.gikh(["verify", source.path], in: work)
            #expect(verified.status == 0, "\(name): \(verified)")
            #expect(verified.standardOutput.contains("no problems"), "\(name): \(verified)")
        }
    }

    @Test func theRejectedLabelIsGoneFromTheSourcesAndTheDocuments() throws {
        var found: [String] = []
        var read = 0
        for directory in ["Sources", "docs"] {
            let base = Self.root.appending(path: directory)
            guard let enumerator = FileManager.default.enumerator(at: base, includingPropertiesForKeys: nil) else {
                Issue.record("no directory \(directory)")
                continue
            }
            for case let url as URL in enumerator where ["swift", "md", "yaml", "txt"].contains(url.pathExtension) {
                guard let text = try? String(contentsOf: url, encoding: .utf8) else { continue }
                read += 1
                if text.contains("gikh_writeTheTypeNameBeforeInit") { found.append(url.lastPathComponent) }
            }
        }
        #expect(read > 20, "the walk found only \(read) files")
        #expect(found.isEmpty, "the rejected label of D-0131 is still written in: \(found)")
    }
}
