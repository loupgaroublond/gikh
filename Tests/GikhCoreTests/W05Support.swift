// Shared helpers for the W05 tests (`gikh fmt`, the bidi annotator, `gikh verify`, C→B and the
// byte-exact B→C→B round trip).
//
// Design rules (docs/w05-test-plan.md, section 0):
//  * Every fmt output, round-trip result and expected file is compared byte for byte
//    (`expectBytes`: `Array(a.utf8) == Array(b.utf8)`). Nothing is ever removed or normalized
//    on either side before comparing. Yiddish strings in values are compared by scalars or
//    through fingerprints (`fp`), never with `String ==`.
//  * Fixtures under Tests/Fixtures/W05 (except `builds/`) are stored in the escaped notation
//    (`⟨RLM⟩`, `⟨U+0020⟩`, ...) and decoded by `W05.decode`, a copy of W04's strict decoder.
//  * Invisible and pointed characters are written `\u{...}` in Swift; four-digit escapes without
//    braces are never used.
//  * The tests use the W05 fixture lexicon (L5) only: they never read `lexicon/` and never call
//    `KeywordTable.compiled` or `SpellingTable.compiled`. They never import swift-syntax.
//
// `scalars`, `str`, `hexScalars`, `expectScalars`, `fp(_:)` for strings, scalars, `ModeBError`,
// `TextPosition`, `ModeBToken`, `SourceMapEntry`, `BToCError`, `pos`, `expectModeBError` and
// `w03Positions` come from the locked W02, W03 and W04 support files (used, not changed).

import Foundation
import Testing
import GikhCore

// MARK: - Failures of the test helpers themselves

struct W05Failure: Error, CustomStringConvertible {
    var description: String
    init(_ description: String) { self.description = description }
}

// MARK: - Fixtures, decoding, tables

enum W05 {
    /// `Tests/Fixtures`, located from this file.
    static let fixturesRoot: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures")
        .standardizedFileURL

    /// A file under `Tests/Fixtures` (`W05/fmt/code.gikh`, `W04/corpus/basics.gikh`, ...) read as
    /// UTF-8, byte for byte, without any processing. A missing, unreadable or non-UTF-8 file is a
    /// failure.
    static func rawText(_ relative: String) throws -> String {
        let data = try Data(contentsOf: fixturesRoot.appending(path: relative))
        guard let text = String(validating: data, as: UTF8.self) else {
            throw W05Failure("fixture \(relative) is not valid UTF-8")
        }
        return text
    }

    /// A file under `Tests/Fixtures` in the escaped notation, decoded.
    static func decoded(_ relative: String) throws -> String {
        do {
            return try decode(try rawText(relative))
        } catch let failure as W05Failure {
            throw W05Failure("\(relative): \(failure.description)")
        }
    }

    /// A W05 fixture (`fmt/code.gikh`, ...), decoded.
    static func fixture(_ relative: String) throws -> String { try decoded("W05/\(relative)") }

    // MARK: Decoder (a copy of W04.decode; docs/w05-test-plan.md section 0.1)

    /// Decodes `⟨RLM⟩` U+200F, `⟨RLI⟩` U+2067, `⟨LRI⟩` U+2066, `⟨FSI⟩` U+2068, `⟨PDI⟩` U+2069 and
    /// `⟨U+` four to six uppercase hex digits `⟩`. Everything else is copied unchanged. Strict:
    /// an unknown or malformed escape, a stray or nested bracket, a hex value that is not a
    /// Unicode scalar, or a `⟨` / `⟩` left in the decoded text throws.
    static func decode(_ escaped: String) throws -> String {
        let input = Array(escaped.unicodeScalars)
        var out = String.UnicodeScalarView()
        var i = 0
        while i < input.count {
            let s = input[i]
            if s.value == 0x27E9 { throw W05Failure("unmatched closing bracket at scalar \(i)") }
            guard s.value == 0x27E8 else {
                out.append(s)
                i += 1
                continue
            }
            var j = i + 1
            while j < input.count, input[j].value != 0x27E9, input[j].value != 0x27E8 { j += 1 }
            guard j < input.count, input[j].value == 0x27E9 else {
                throw W05Failure("unterminated or nested opening bracket at scalar \(i)")
            }
            let body = input[(i + 1)..<j]
            guard body.allSatisfy({ $0.value > 0x20 && $0.value < 0x7F }) else {
                throw W05Failure("escape at scalar \(i) is empty or has a non-ASCII or blank scalar")
            }
            let name = String(String.UnicodeScalarView(body))
            let decoded: Unicode.Scalar
            switch name {
            case "RLM": decoded = "\u{200F}"
            case "RLI": decoded = "\u{2067}"
            case "LRI": decoded = "\u{2066}"
            case "FSI": decoded = "\u{2068}"
            case "PDI": decoded = "\u{2069}"
            default:
                guard name.hasPrefix("U+") else { throw W05Failure("unknown escape \(name) at scalar \(i)") }
                let hex = Array(name.unicodeScalars.dropFirst(2))
                guard (4...6).contains(hex.count),
                    hex.allSatisfy({ ("0"..."9").contains($0) || ("A"..."F").contains($0) }),
                    let value = UInt32(String(String.UnicodeScalarView(hex)), radix: 16),
                    let scalar = Unicode.Scalar(value)
                else { throw W05Failure("malformed or invalid scalar escape \(name) at scalar \(i)") }
                decoded = scalar
            }
            out.append(decoded)
            i = j + 1
        }
        if out.contains(where: { $0.value == 0x27E8 || $0.value == 0x27E9 }) {
            throw W05Failure("a bracket is left in the decoded text")
        }
        return String(out)
    }

    // MARK: L5, T5, S5, F, D, V (plan section 0.4)

    /// L5: the W05 fixture lexicon.
    static func lexicon() throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: try fixture("lexicon/canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try fixture("lexicon/suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try fixture("lexicon/candidates.yaml"), file: "candidates.yaml"))
    }

    /// T5.
    static func keywords() throws -> KeywordTable { try KeywordTable.generate(from: try lexicon()).table }

    /// S5.
    static func spellings() throws -> SpellingTable { SpellingTable.generate(from: try lexicon()) }

    /// F: the W04 fixture fallback table, label `table.yaml`.
    static func fallbacks() throws -> FallbackTable {
        try FallbackTable.load(SourceText(text: try decoded("W04/fallbacks/table.yaml"), file: "table.yaml"))
    }

    /// D = (T5, F).
    static func dictionaries() throws -> ModeCDictionaries {
        ModeCDictionaries(keywords: try keywords(), fallbacks: try fallbacks())
    }

    /// V = (T5, S5, F).
    static func verifier() throws -> Verifier {
        Verifier(keywords: try keywords(), spellings: try spellings(), fallbacks: try fallbacks())
    }

    /// `fmt(x)`: `try ModeBFormatter.format(x, spellings: S5).text` (or with `spellings`).
    static func fmt(_ text: String, spellings: SpellingTable? = nil) throws -> String {
        try ModeBFormatter.format(text, spellings: try spellings ?? W05.spellings()).text
    }

    /// The lexer with an empty keyword table (plan section 3, item 2).
    static func emptyLexer() throws -> ModeBLexer { ModeBLexer(keywords: try KeywordTable(rows: [])) }

    // MARK: Fixture lists

    /// The 20 fixtures of plan section 1.2, `fmt/<name>.gikh` and `fmt/<name>.expected`.
    static let fmtNames = [
        "code", "tabs", "blank", "trailing", "comment-only", "trailing-comment", "block-comment",
        "string", "raw-string", "multi-line-string", "ltr-runs", "numbers", "regex", "pound-if",
        "backticks", "crlf", "markers-in-text", "remark", "spelling", "gershayim",
    ]

    /// The six W04 corpus fixtures (plan section 1.3).
    static let w04CorpusNames = ["basics", "names", "modules", "fallback", "crlf", "sourcemap"]

    /// Every `.expected` of `fmt/`, `w04-corpus/` and `showcase/`, as W05-relative paths: the
    /// round-trip corpus of plan section 4 (27 texts).
    static let expectedFiles: [String] =
        fmtNames.map { "fmt/\($0).expected" } + w04CorpusNames.map { "w04-corpus/\($0).expected" }
        + ["showcase/showcase.expected"]

    /// The W03 `.gikh` fixtures of `corpus/`, `slashes/`, `strings/`, as `W03/<dir>/<name>.gikh`,
    /// found on disk and sorted (27 expected).
    static let w03GikhFiles: [String] = {
        var result: [String] = []
        for directory in ["corpus", "slashes", "strings"] {
            let url = fixturesRoot.appending(path: "W03/\(directory)")
            let names = (try? FileManager.default.contentsOfDirectory(atPath: url.path(percentEncoded: false))) ?? []
            result += names.filter { $0.hasSuffix(".gikh") }.sorted().map { "W03/\(directory)/\($0)" }
        }
        return result
    }()

    /// The W05.1 corpus (plan section 2), as `Tests/Fixtures`-relative paths: every `fmt/*.gikh`,
    /// `showcase/showcase.gikh`, every `.expected` of the round-trip corpus, the six W04 corpus
    /// inputs and the 27 W03 `.gikh` fixtures.
    static let idempotenceCorpus: [String] =
        fmtNames.map { "W05/fmt/\($0).gikh" } + ["W05/showcase/showcase.gikh"]
        + expectedFiles.map { "W05/\($0)" }
        + w04CorpusNames.map { "W04/corpus/\($0).gikh" }
        + w03GikhFiles

    /// The `gikhPath` used for round-trip text `relative` (`fmt/code.expected` → `/fixtures/code.gikh`).
    static func gikhPath(_ relative: String) -> String {
        let file = relative.split(separator: "/").last.map(String.init) ?? relative
        let name = file.hasSuffix(".expected") ? String(file.dropLast(".expected".count)) : file
        return "/fixtures/\(name).gikh"
    }

    // MARK: Scalars

    /// The five bidi markers.
    static let markers: [Unicode.Scalar] = ["\u{200F}", "\u{2067}", "\u{2066}", "\u{2068}", "\u{2069}"]

    static func isMarker(_ s: Unicode.Scalar) -> Bool { markers.contains(s) }

    static func markerCount(_ text: String) -> Int { text.unicodeScalars.filter { isMarker($0) }.count }

    static func count(_ scalar: Unicode.Scalar, in text: String) -> Int {
        text.unicodeScalars.filter { $0 == scalar }.count
    }

    /// FV §2.5: Alphabetic and not in a right-to-left script range.
    static func isLeftToRightLetter(_ s: Unicode.Scalar) -> Bool {
        guard s.properties.isAlphabetic else { return false }
        let rtl: [ClosedRange<UInt32>] = [
            0x0590...0x08FF, 0xFB1D...0xFDFF, 0xFE70...0xFEFF, 0x10800...0x10FFF, 0x1E800...0x1EFFF,
        ]
        return !rtl.contains { $0.contains(s.value) }
    }

    static func isLeftToRightWord(_ token: ModeBToken) -> Bool {
        token.kind == .word && token.text.unicodeScalars.contains { isLeftToRightLetter($0) }
    }

    /// True if `token` is a `marker` token holding exactly `scalar`.
    static func isMarkerToken(_ token: ModeBToken?, _ scalar: Unicode.Scalar) -> Bool {
        guard let token, token.kind == .marker else { return false }
        return Array(token.text.unicodeScalars) == [scalar]
    }

    /// The text of `text` up to (not including) its first `\n`, or all of it.
    static func firstLine(_ text: String) -> String {
        String(String.UnicodeScalarView(text.unicodeScalars.prefix { $0.value != 0x0A }))
    }
}

// MARK: - Byte-exact comparison

/// `Array(actual.utf8) == Array(expected.utf8)`; on failure the scalars of both are shown.
func expectBytes(
    _ actual: String, _ expected: String, _ context: String,
    sourceLocation: Testing.SourceLocation = #_sourceLocation
) {
    let same = Array(actual.utf8) == Array(expected.utf8)
    #expect(
        same,
        "\(context): bytes differ:\n got      [\(hexScalars(actual))]\n expected [\(hexScalars(expected))]",
        sourceLocation: sourceLocation)
}

/// "Insertion only" (plan section 6, item 3): walking `output` and `input` together, every scalar
/// of `output` that does not equal the next unmatched scalar of `input` is one of the five
/// markers, and all of `input` is matched. Returns nil if so, otherwise a description of the
/// first violation. Nothing is removed from either text.
func insertionOnlyViolation(output: String, input: String) -> String? {
    let out = Array(output.unicodeScalars)
    let inp = Array(input.unicodeScalars)
    var j = 0
    for (i, s) in out.enumerated() {
        if j < inp.count, s == inp[j] {
            j += 1
        } else if !W05.isMarker(s) {
            return "output scalar \(i) U+\(String(s.value, radix: 16, uppercase: true)) is neither the next input scalar (\(j)) nor a marker"
        }
    }
    return j == inp.count ? nil : "only \(j) of \(inp.count) input scalars were matched"
}

// MARK: - Fingerprints of the W05 types (every string with its scalars)

func fp(_ scalars: [Unicode.Scalar]) -> String { "[\(scalars.map { fp($0) }.joined(separator: " "))]" }

func fp(_ r: SpellingRow) -> String { "row(\(fp(r.variant)) -> \(fp(r.official)))" }

func fp(_ e: SpellingTableError) -> String {
    switch e {
    case .duplicateVariant(let first, let second): return "duplicateVariant(first: \(fp(first)), second: \(fp(second)))"
    }
}

func fp(_ k: FormatChange.Kind) -> String {
    switch k {
    case .presentationForm(let scalar, let stored): return "presentationForm(\(fp(scalar)), \(fp(stored)))"
    case .markOrder: return "markOrder"
    case .spellingVariant(let variant, let official): return "spellingVariant(\(fp(variant)), \(fp(official)))"
    }
}

func fp(_ c: FormatChange) -> String { "change(\(fp(c.kind)) at \(fp(c.position)))" }

func fp(_ e: CToBError) -> String {
    switch e {
    case .headerMismatch: return "headerMismatch"
    case .slashes(let m): return "slashes(\(fp(m)))"
    case .sourceMapMismatch(let entry): return "sourceMapMismatch(\(fp(entry)))"
    }
}

func fp(_ k: VerifyProblem.Kind) -> String {
    switch k {
    case .unreadable(let e): return "unreadable(\(fp(e)))"
    case .markerInsideToken(let m): return "markerInsideToken(\(fp(m)))"
    case .presentationForm(let scalar, let stored): return "presentationForm(\(fp(scalar)), \(fp(stored)))"
    case .markOrder: return "markOrder"
    case .spellingVariant(let variant, let official): return "spellingVariant(\(fp(variant)), \(fp(official)))"
    case .noMarkers: return "noMarkers"
    case .misplacedMarkers(let found, let expected): return "misplacedMarkers(found: \(fp(found)), expected: \(fp(expected)))"
    case .roundTripChanges(let from, let to): return "roundTripChanges(\(fp(from)), \(fp(to)))"
    case .bToCFailed(let e): return "bToCFailed(\(fp(e)))"
    case .cToBFailed(let e): return "cToBFailed(\(fp(e)))"
    }
}

/// `line:column: message` with the message's scalars (plan section 5: problems are compared as
/// (line, column, message)).
func fpLine(_ p: VerifyProblem) -> String { "\(p.position.line):\(p.position.column): \(fp(p.message))" }

func fpLine(_ line: Int, _ column: Int, _ message: String) -> String { "\(line):\(column): \(fp(message))" }

// MARK: - Expecting errors

/// Runs `body`, which must throw exactly `expected` (compared through fingerprints).
func expectCToBError<T>(
    _ expected: CToBError,
    sourceLocation: Testing.SourceLocation = #_sourceLocation,
    _ body: () throws -> T
) {
    do {
        _ = try body()
        Issue.record("expected \(fp(expected)) but nothing was thrown", sourceLocation: sourceLocation)
    } catch let error as CToBError {
        #expect(fp(error) == fp(expected), sourceLocation: sourceLocation)
    } catch {
        Issue.record(
            "expected \(fp(expected)) but got a different kind of error: \(error)", sourceLocation: sourceLocation)
    }
}

/// Runs `body`, which must throw exactly `expected` (compared through fingerprints).
func expectSpellingTableError<T>(
    _ expected: SpellingTableError,
    sourceLocation: Testing.SourceLocation = #_sourceLocation,
    _ body: () throws -> T
) {
    do {
        _ = try body()
        Issue.record("expected \(fp(expected)) but nothing was thrown", sourceLocation: sourceLocation)
    } catch let error as SpellingTableError {
        #expect(fp(error) == fp(expected), sourceLocation: sourceLocation)
    } catch {
        Issue.record(
            "expected \(fp(expected)) but got a different kind of error: \(error)", sourceLocation: sourceLocation)
    }
}
