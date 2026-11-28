// Shared helpers for the locked W04 tests (B→C, the source map, fallbacks, diagnostics).
//
// Design rules (docs/w04-test-plan.md, section 0):
//  * Yiddish text is never compared with `String ==`. Strings are compared by their scalars
//    (`expectScalars`, from W02Support.swift) or through fingerprints (`fp`), which render every
//    string together with its scalars in hex, so two renders are equal only if the scalars are.
//  * Fixtures under Tests/Fixtures/W04/{corpus,lexicon,fallbacks} are stored in the escaped
//    notation (`⟨RLM⟩`, `⟨U+05BC⟩`, ...) and decoded by `W04.decode`, a copy of W03's strict
//    decoder (W03's support code is locked and not used here).
//  * Invisible and pointed characters are written `\u{...}` in Swift; four-digit escapes
//    without braces are never used (the agent file tools turn them into the literal character).
//  * The tests never read `lexicon/` or `tasks/`, never call `KeywordTable.compiled` and never
//    import swift-syntax.
//
// `scalars`, `str`, `hexScalars`, `expectScalars`, `fp(_:)` for strings, locations, `GikhError`,
// `ModeBError` and `TextPosition` come from W02Support.swift and W03Support.swift (locked).

import Foundation
import Testing
import GikhCore

// MARK: - Failures of the test helpers themselves

struct W04Failure: Error, CustomStringConvertible {
    var description: String
    init(_ description: String) { self.description = description }
}

// MARK: - Fixtures, decoding, dictionaries

enum W04 {
    /// `Tests/Fixtures/W04`, located from this file.
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/W04")
        .standardizedFileURL

    static func fixtureURL(_ relative: String) -> URL {
        fixturesDirectory.appending(path: relative)
    }

    /// A fixture file read as UTF-8, byte for byte, without any processing. A missing,
    /// unreadable, non-UTF-8 or empty file is a failure.
    static func rawText(_ relative: String) throws -> String {
        let data = try Data(contentsOf: fixtureURL(relative))
        guard !data.isEmpty else { throw W04Failure("fixture \(relative) is empty") }
        guard let text = String(validating: data, as: UTF8.self) else {
            throw W04Failure("fixture \(relative) is not valid UTF-8")
        }
        return text
    }

    /// A fixture file in the escaped notation, decoded.
    static func fixture(_ relative: String) throws -> String {
        do {
            return try decode(try rawText(relative))
        } catch let failure as W04Failure {
            throw W04Failure("\(relative): \(failure.description)")
        }
    }

    // MARK: Decoder (a copy of W03.decode; docs/w03-test-plan.md section 0.1)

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
            if s.value == 0x27E9 { throw W04Failure("unmatched closing bracket at scalar \(i)") }
            guard s.value == 0x27E8 else {
                out.append(s)
                i += 1
                continue
            }
            var j = i + 1
            while j < input.count, input[j].value != 0x27E9, input[j].value != 0x27E8 { j += 1 }
            guard j < input.count, input[j].value == 0x27E9 else {
                throw W04Failure("unterminated or nested opening bracket at scalar \(i)")
            }
            let body = input[(i + 1)..<j]
            guard body.allSatisfy({ $0.value > 0x20 && $0.value < 0x7F }) else {
                throw W04Failure("escape at scalar \(i) is empty or has a non-ASCII or blank scalar")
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
                guard name.hasPrefix("U+") else { throw W04Failure("unknown escape \(name) at scalar \(i)") }
                let hex = Array(name.unicodeScalars.dropFirst(2))
                guard (4...6).contains(hex.count),
                    hex.allSatisfy({ ("0"..."9").contains($0) || ("A"..."F").contains($0) }),
                    let value = UInt32(String(String.UnicodeScalarView(hex)), radix: 16),
                    let scalar = Unicode.Scalar(value)
                else { throw W04Failure("malformed or invalid scalar escape \(name) at scalar \(i)") }
                decoded = scalar
            }
            out.append(decoded)
            i = j + 1
        }
        if out.contains(where: { $0.value == 0x27E8 || $0.value == 0x27E9 }) {
            throw W04Failure("a bracket is left in the decoded text")
        }
        return String(out)
    }

    // MARK: The fixture lexicon, T, F and D (plan section 0.4, 0.5)

    static func lexicon() throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: try fixture("lexicon/canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try fixture("lexicon/suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try fixture("lexicon/candidates.yaml"), file: "candidates.yaml"))
    }

    /// T: `KeywordTable.generate(from:)` on the fixture lexicon.
    static func table() throws -> KeywordTable {
        try KeywordTable.generate(from: try lexicon()).table
    }

    /// F: the fixture fallback table, label `table.yaml`.
    static func fallbackTable() throws -> FallbackTable {
        try FallbackTable.load(SourceText(text: try fixture("fallbacks/table.yaml"), file: "table.yaml"))
    }

    /// D: T and F.
    static func dictionaries() throws -> ModeCDictionaries {
        ModeCDictionaries(keywords: try table(), fallbacks: try fallbackTable())
    }

    // MARK: The corpus (plan section 1.5)

    static let corpusNames = ["basics", "names", "modules", "fallback", "crlf", "sourcemap"]

    /// The `gikhPath` label of corpus fixture `name` (plan section 0.10).
    static func gikhPath(_ name: String) -> String { "/fixtures/\(name).gikh" }

    /// The decoded Mode B input of corpus fixture `name`.
    static func input(_ name: String) throws -> String { try fixture("corpus/\(name).gikh") }

    /// The decoded golden Mode C file of corpus fixture `name`.
    static func expected(_ name: String) throws -> String { try fixture("corpus/\(name).expected") }

    /// B→C of corpus fixture `name` with `dictionaries` (D if nil).
    static func transpile(_ name: String, dictionaries: ModeCDictionaries? = nil) throws -> ModeCFile {
        try BToC.transpile(
            try input(name), gikhPath: gikhPath(name), dictionaries: try dictionaries ?? W04.dictionaries())
    }

    // MARK: Lines and positions

    /// The number of line ends in `scalars`: `\n`, `\r\n` and a lone `\r` count one each.
    static func lineEndCount(_ scalars: [Unicode.Scalar]) -> Int {
        var count = 0
        var i = 0
        while i < scalars.count {
            if scalars[i].value == 0x0D {
                count += 1
                if i + 1 < scalars.count, scalars[i + 1].value == 0x0A { i += 1 }
            } else if scalars[i].value == 0x0A {
                count += 1
            }
            i += 1
        }
        return count
    }

    static func lineEndCount(_ text: String) -> Int { lineEndCount(Array(text.unicodeScalars)) }

    /// For every scalar index of `scalars` (and the index just past the end), its 1-based line
    /// and 1-based column. Lines end after `\n`, `\r\n` or a lone `\r`. Columns count UTF-8
    /// bytes if `utf8Columns`, otherwise scalars.
    static func positions(_ scalars: [Unicode.Scalar], utf8Columns: Bool) -> [LineColumn] {
        var result: [LineColumn] = []
        result.reserveCapacity(scalars.count + 1)
        var line = 1
        var column = 1
        var i = 0
        while i < scalars.count {
            let s = scalars[i]
            result.append(LineColumn(line: line, column: column))
            if s.value == 0x0D, i + 1 < scalars.count, scalars[i + 1].value == 0x0A {
                // `\r\n`: the `\n` is still on this line; the next scalar starts a new one.
                result.append(LineColumn(line: line, column: column + 1))
                line += 1
                column = 1
                i += 2
                continue
            }
            if s.value == 0x0A || s.value == 0x0D {
                line += 1
                column = 1
            } else {
                column += utf8Columns ? String(s).utf8.count : 1
            }
            i += 1
        }
        result.append(LineColumn(line: line, column: column))
        return result
    }

    /// The scalar index at which (line, column) starts in a text whose `positions` are given, or
    /// nil if no scalar starts there.
    static func index(of position: LineColumn, in positions: [LineColumn]) -> Int? {
        positions.firstIndex(of: position)
    }

    /// True if `needle`'s scalars occur in `haystack`'s scalars.
    static func containsScalars(_ haystack: String, _ needle: String) -> Bool {
        let hay = Array(haystack.unicodeScalars)
        let pin = Array(needle.unicodeScalars)
        guard !pin.isEmpty, pin.count <= hay.count else { return pin.isEmpty }
        for i in 0...(hay.count - pin.count) where Array(hay[i..<(i + pin.count)]) == pin {
            return true
        }
        return false
    }

    /// True if `a` and `b` have the same scalars.
    static func same(_ a: String, _ b: String) -> Bool {
        Array(a.unicodeScalars) == Array(b.unicodeScalars)
    }

    /// The five bidi markers.
    static let markers: [Unicode.Scalar] = ["\u{200F}", "\u{2067}", "\u{2066}", "\u{2068}", "\u{2069}"]

    // MARK: Source map entries

    /// A row of the plan's map tables: (swiftLine, swiftColumn, gikhLine, gikhColumn, kind,
    /// swiftText, gikhText).
    typealias Row = (Int, Int, Int, Int, SourceMapEntryKind, String, String)

    static func entry(_ row: Row) -> SourceMapEntry {
        SourceMapEntry(
            kind: row.4, swiftLine: row.0, swiftColumn: row.1, gikhLine: row.2, gikhColumn: row.3,
            swiftText: row.5, gikhText: row.6)
    }

    /// The fixture fallback entry builder (`location` as given).
    static func fallback(
        _ protocolName: String, _ englishProtocol: String, _ member: String, _ englishMember: String,
        _ task: String, _ location: Loc?
    ) -> FallbackEntry {
        FallbackEntry(
            kind: .requirement, protocolName: protocolName, englishProtocol: englishProtocol,
            member: member, englishMember: englishMember, task: task, location: location)
    }
}

// MARK: - Fingerprints of the W04 types (every string with its scalars)

func fp(_ k: SourceMapEntryKind) -> String { k.rawValue }

func fp(_ e: SourceMapEntry) -> String {
    "(\(e.swiftLine), \(e.swiftColumn), \(e.gikhLine), \(e.gikhColumn), \(e.kind.rawValue), \(fp(e.swiftText)), \(fp(e.gikhText)))"
}

func fp(_ m: SourceMap) -> String {
    "map(\(fp(m.gikhPath)); \(m.entries.map { fp($0) }.joined(separator: "; ")))"
}

func fp(_ p: LineColumn?) -> String { p.map { "\($0.line):\($0.column)" } ?? "nil" }

func fp(_ e: FallbackEntry) -> String {
    "fallback(\(e.kind.rawValue) \(fp(e.protocolName)) \(fp(e.englishProtocol)) \(fp(e.member)) \(fp(e.englishMember)) \(fp(e.task)) \(e.location.map { fp($0) } ?? "nil"))"
}

func fp(_ e: FallbackTableError) -> String {
    switch e {
    case .file(let g): return "file(\(fp(g)))"
    case .invalidValue(let l, let key): return "invalidValue(\(fp(l)), key: \(fp(key)))"
    case .duplicate(let a, let b): return "duplicate(first: \(fp(a)), second: \(fp(b)))"
    }
}

func fp(_ p: FallbackTaskProblem) -> String {
    switch p {
    case .noTaskFile(let e): return "noTaskFile(\(fp(e)))"
    case .severalTaskFiles(let e, let names): return "severalTaskFiles(\(fp(e)), \(names.map { fp($0) }))"
    case .notAFallbackTask(let e, let name, let kind):
        return "notAFallbackTask(\(fp(e)), \(fp(name)), kind: \(fp(kind)))"
    }
}

func fp(_ e: BToCError) -> String {
    switch e {
    case .modeB(let m): return "modeB(\(fp(m)))"
    case .sourceLocationDirective(let p): return "sourceLocationDirective(\(fp(p)))"
    }
}

// MARK: - Expecting errors

/// Runs `body`, which must throw exactly `expected` (compared through fingerprints).
func expectBToCError<T>(
    _ expected: BToCError,
    sourceLocation: Testing.SourceLocation = #_sourceLocation,
    _ body: () throws -> T
) {
    do {
        _ = try body()
        Issue.record("expected \(fp(expected)) but nothing was thrown", sourceLocation: sourceLocation)
    } catch let error as BToCError {
        #expect(fp(error) == fp(expected), sourceLocation: sourceLocation)
    } catch {
        Issue.record(
            "expected \(fp(expected)) but got a different kind of error: \(error)", sourceLocation: sourceLocation)
    }
}

/// Runs `body` and returns the `FallbackTableError` it threw, or nil if it threw nothing. Any
/// other kind of error is recorded as a failure.
func thrownFallbackError<T>(
    sourceLocation: Testing.SourceLocation = #_sourceLocation,
    _ body: () throws -> T
) -> FallbackTableError? {
    do {
        _ = try body()
        return nil
    } catch let error as FallbackTableError {
        return error
    } catch {
        Issue.record("unexpected error type: \(error)", sourceLocation: sourceLocation)
        return nil
    }
}

/// Runs `body`, which must throw exactly `expected` (compared through fingerprints).
func expectFallbackError<T>(
    _ expected: FallbackTableError,
    sourceLocation: Testing.SourceLocation = #_sourceLocation,
    _ body: () throws -> T
) {
    guard let error = thrownFallbackError(sourceLocation: sourceLocation, body) else {
        Issue.record("expected \(fp(expected)) but nothing was thrown", sourceLocation: sourceLocation)
        return
    }
    #expect(fp(error) == fp(expected), sourceLocation: sourceLocation)
}

/// Runs `body`, which must throw `SourceMapError.malformed(line: line)`.
func expectMalformed<T>(
    line: Int, _ context: String,
    sourceLocation: Testing.SourceLocation = #_sourceLocation,
    _ body: () throws -> T
) {
    do {
        _ = try body()
        Issue.record("\(context): expected malformed(line: \(line)) but nothing was thrown", sourceLocation: sourceLocation)
    } catch let error as SourceMapError {
        #expect(error == .malformed(line: line), "\(context)", sourceLocation: sourceLocation)
    } catch {
        Issue.record("\(context): unexpected error type: \(error)", sourceLocation: sourceLocation)
    }
}
