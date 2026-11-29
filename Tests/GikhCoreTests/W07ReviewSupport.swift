// Shared helpers for the W07 review tests (task 0105, D-0057): runs of the generator on the small
// fixtures under Tests/Fixtures/W07/review/, and a plain reader of the generated Swift text.
//
// Rules as in W07Support.swift: Yiddish is compared by scalars (`expectScalars`, `fp`), whole texts
// by UTF-8 bytes (`expectW07Bytes`); `\u{...}` with braces only; no swift-syntax, no subprocess;
// the tests read only Tests/Fixtures/W07/review/ (and nothing under lexicon/, bibliotek/, tasks/).

import Foundation
import Testing
import GikhCore

enum W07Review {
    /// The fixture lexicon of the review fixtures.
    static func lexicon() throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: try W07.text("review/lexicon/canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try W07.text("review/lexicon/suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try W07.text("review/lexicon/candidates.yaml"), file: "candidates.yaml"))
    }

    static func config(_ directory: String) throws -> BibliotekConfig {
        try BibliotekConfig.load(SourceText(text: try W07.text("review/\(directory)/config.yaml"), file: "config.yaml"))
    }

    static func selectionText(_ directory: String) throws -> String {
        try W07.text("review/\(directory)/selection.yaml")
    }

    /// The interfaces the configuration names (`file:` items), in configuration order, labelled
    /// with their file names.
    static func interfaces(_ directory: String, config: BibliotekConfig) throws -> [InterfaceText] {
        try config.interfaces.map { location in
            guard case .file(let path) = location.source else {
                throw W07Failure("review/\(directory): only file: interfaces are used by the fixtures")
            }
            return InterfaceText(
                module: location.module, source: SourceText(text: try W07.text("review/\(directory)/\(path)"), file: path))
        }
    }

    /// The generator on one review fixture directory (selection text replaceable).
    static func generate(_ directory: String, selection: String? = nil) throws -> BibliotekGeneration {
        let config = try config(directory)
        return try BibliotekGenerator.generate(
            interfaces: try interfaces(directory, config: config), config: config,
            selection: try BibliotekSelection.load(
                SourceText(text: try selection ?? selectionText(directory), file: "selection.yaml")),
            lexicon: try lexicon(), sdkVersion: "fixture")
    }

    /// The wrapper module's file of a one-group run (the first generated file).
    static func wrapper(_ generation: BibliotekGeneration) throws -> GeneratedFile {
        guard generation.files.count == 2, let first = generation.files.first else {
            throw W07Failure("expected 2 generated files, got \(generation.files.map { fp($0) })")
        }
        return first
    }

    static let wrapperPath = "\u{05F4}קיט/\u{05F4}קיט.swift"

    // MARK: Reading generated text (BG §7.3, §7.4: declarations separated by one empty line)

    /// The top-level blocks of a generated file: the text split at empty lines, without the
    /// header comment block and the import block.
    static func declarationBlocks(_ text: String) -> [String] {
        text.components(separatedBy: "\n\n")
            .map { $0.hasSuffix("\n") ? String($0.dropLast()) : $0 }
            .filter { block in
                let first = block.split(separator: "\n").first.map(String.init) ?? ""
                return !first.hasPrefix("//") && !first.hasPrefix("@_exported import") && !first.hasPrefix("import ")
                    && !block.isEmpty
            }
    }

    /// The header and import blocks of a generated file.
    static func headerBlocks(_ text: String) -> [String] {
        text.components(separatedBy: "\n\n").filter { block in
            let first = block.split(separator: "\n").first.map(String.init) ?? ""
            return first.hasPrefix("//") || first.hasPrefix("@_exported import") || first.hasPrefix("import ")
        }
    }

    /// True for a block that declares only type aliases (top level, or inside one extension).
    static func isTypeAliasBlock(_ block: String) -> Bool {
        let lines = block.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        let inner = lines.filter { !$0.hasPrefix("extension ") && $0 != "}" }
        return !inner.isEmpty && inner.allSatisfy { $0.hasPrefix("public typealias ") }
    }

    /// The index of the line of `lines` that introduces the forwarding member: the first line
    /// that contains ` func `, ` init(`, ` init?(`, ` var ` or ` subscript(` after `public`.
    static func declarationLineIndex(_ lines: [String]) -> Int? {
        lines.firstIndex { line in
            guard let range = line.range(of: "public ") else { return false }
            let rest = line[range.upperBound...]
            return rest.contains("func ") || rest.hasPrefix("init(") || rest.hasPrefix("init?(")
                || rest.contains("var ") || rest.hasPrefix("subscript(") || rest.contains("init(")
        }
    }

    /// Occurrences of `needle` in `text` (non-overlapping, by scalars).
    static func count(_ needle: String, in text: String) -> Int {
        let n = Array(needle.unicodeScalars)
        let h = Array(text.unicodeScalars)
        guard !n.isEmpty, h.count >= n.count else { return 0 }
        var result = 0
        var i = 0
        while i + n.count <= h.count {
            if Array(h[i..<(i + n.count)]) == n {
                result += 1
                i += n.count
            } else {
                i += 1
            }
        }
        return result
    }

    /// The block whose declaration line contains `marker` (by scalars), or a failure.
    static func block(containing marker: String, in text: String) throws -> String {
        let hits = declarationBlocks(text).filter { count(marker, in: $0) > 0 }
        guard hits.count == 1 else {
            throw W07Failure("\(hits.count) blocks contain \(fp(marker)), expected 1")
        }
        return hits[0]
    }

    /// `block` without the attribute `@_disfavoredOverload` (a line holding only it is removed;
    /// on a line with other text it is removed with the one space after it). For comparing the
    /// rest of a block exactly whatever D-0057 item 1's placement.
    static func withoutDisfavored(_ block: String) -> String {
        block.split(separator: "\n", omittingEmptySubsequences: false).compactMap { line -> String? in
            let s = String(line)
            if s.trimmingCharacters(in: .whitespaces) == "@_disfavoredOverload" { return nil }
            return s.replacingOccurrences(of: "@_disfavoredOverload ", with: "")
        }.joined(separator: "\n")
    }
}
