// Shared helpers for the locked W03 tests.
//
// Design rules (docs/w03-test-plan.md, section 0):
//  * Yiddish text is never compared with `String ==` (canonical equivalence would hide a
//    presentation form or a different mark order). Everything is compared through its Unicode
//    scalars: `expectScalars` and the fingerprints (`fp`), which render a string as its scalars.
//  * Fixtures are stored in the escaped notation (`⟨RLM⟩`, `⟨U+05B7⟩`, ...) and decoded by
//    `W03.decode`, which is strict: anything it does not know is a failure, not pass-through.
//  * Nothing is ever stripped, trimmed or normalized before a comparison.
//  * Invisible and pointed characters are written `\u{...}` in Swift; four-digit `\uXXXX` is never
//    used (the agent file tools turn it into the literal character).
//  * The tests never import swift-syntax, never read `lexicon/` and never use
//    `KeywordTable.compiled`.
//
// `scalars`, `hexScalars`, `expectScalars`, `fp(_:)` for strings and lexicon types, `Loc` and
// `ref(...)` come from W02Support.swift (locked).

import Foundation
import Testing
import GikhCore
import struct GikhCore.TextRange  // Foundation (CoreServices) also has a `TextRange`

// MARK: - Failures of the test helpers themselves

struct W03Failure: Error, CustomStringConvertible {
    var description: String
    init(_ description: String) { self.description = description }
}

// MARK: - Fixtures, decoding, tables

enum W03 {
    /// `Tests/Fixtures/W03`, located from this file.
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/W03")
        .standardizedFileURL

    static func fixtureURL(_ relative: String) -> URL {
        fixturesDirectory.appending(path: relative)
    }

    /// A fixture file read as UTF-8, byte for byte, without any processing (no BOM handling, no
    /// normalization). A missing, unreadable, non-UTF-8 or empty file is a failure.
    static func rawText(_ relative: String) throws -> String {
        let data = try Data(contentsOf: fixtureURL(relative))
        guard !data.isEmpty else { throw W03Failure("fixture \(relative) is empty") }
        guard let text = String(validating: data, as: UTF8.self) else {
            throw W03Failure("fixture \(relative) is not valid UTF-8")
        }
        return text
    }

    /// A fixture file in the escaped notation, decoded.
    static func fixture(_ relative: String) throws -> String {
        do {
            return try decode(try rawText(relative))
        } catch let failure as W03Failure {
            throw W03Failure("\(relative): \(failure.description)")
        }
    }

    // MARK: Decoder

    /// Decodes the escaped notation of the plan (section 0.1): `⟨RLM⟩` U+200F, `⟨RLI⟩` U+2067,
    /// `⟨LRI⟩` U+2066, `⟨FSI⟩` U+2068, `⟨PDI⟩` U+2069 and `⟨U+` four to six uppercase hex
    /// digits `⟩` for that scalar. Everything else is copied unchanged. Strict: an unknown or
    /// malformed escape, a stray or nested bracket, a hex value that is not a Unicode scalar, or a
    /// `⟨` / `⟩` left in the decoded text throws.
    static func decode(_ escaped: String) throws -> String {
        let input = Array(escaped.unicodeScalars)
        var out = String.UnicodeScalarView()
        var i = 0
        while i < input.count {
            let s = input[i]
            if s.value == 0x27E9 { throw W03Failure("unmatched closing bracket at scalar \(i)") }
            guard s.value == 0x27E8 else {
                out.append(s)
                i += 1
                continue
            }
            var j = i + 1
            while j < input.count, input[j].value != 0x27E9, input[j].value != 0x27E8 { j += 1 }
            guard j < input.count, input[j].value == 0x27E9 else {
                throw W03Failure("unterminated or nested opening bracket at scalar \(i)")
            }
            let body = input[(i + 1)..<j]
            guard body.allSatisfy({ $0.value > 0x20 && $0.value < 0x7F }) else {
                throw W03Failure("escape at scalar \(i) is empty or has a non-ASCII or blank scalar")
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
                guard name.hasPrefix("U+") else { throw W03Failure("unknown escape \(name) at scalar \(i)") }
                let hex = Array(name.unicodeScalars.dropFirst(2))
                guard (4...6).contains(hex.count),
                    hex.allSatisfy({ ("0"..."9").contains($0) || ("A"..."F").contains($0) }),
                    let value = UInt32(String(String.UnicodeScalarView(hex)), radix: 16),
                    let scalar = Unicode.Scalar(value)
                else { throw W03Failure("malformed or invalid scalar escape \(name) at scalar \(i)") }
                decoded = scalar
            }
            out.append(decoded)
            i = j + 1
        }
        if out.contains(where: { $0.value == 0x27E8 || $0.value == 0x27E9 }) {
            throw W03Failure("a bracket is left in the decoded text")
        }
        return String(out)
    }

    // MARK: Fixture lexicon and the table T

    static func lexiconText(_ name: String) throws -> String {
        try rawText("lexicon/\(name)")
    }

    /// The fixture lexicon of the plan (section 1.1). Any of the three YAML texts may be replaced.
    static func lexicon(
        canonical: String? = nil, suggested: String? = nil, candidates: String? = nil
    ) throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: try canonical ?? lexiconText("canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try suggested ?? lexiconText("suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try candidates ?? lexiconText("candidates.yaml"), file: "candidates.yaml"))
    }

    /// `KeywordTable.generate(from:)` on the fixture lexicon (or on `lexicon`).
    static func build(_ lexicon: Lexicon? = nil) throws -> KeywordTableBuild {
        try KeywordTable.generate(from: try lexicon ?? W03.lexicon())
    }

    /// The table T of the plan (section 1.2).
    static func table() throws -> KeywordTable {
        try build().table
    }

    static func lexer() throws -> ModeBLexer {
        ModeBLexer(keywords: try table())
    }

    /// Decodes `escaped`, then lexes it with T.
    static func lex(_ escaped: String) throws -> LexedModeB {
        try lexer().lex(try decode(escaped))
    }

    /// Lexes text that is already decoded.
    static func lexDecoded(_ decoded: String) throws -> LexedModeB {
        try lexer().lex(decoded)
    }

    /// Decodes `escaped`, then parses it with T.
    static func parse(_ escaped: String) throws -> ParsedModeB {
        try ModeBParser.parse(try decode(escaped), keywords: try table())
    }

    static func parseDecoded(_ decoded: String) throws -> ParsedModeB {
        try ModeBParser.parse(decoded, keywords: try table())
    }

    // MARK: Editing lexicon texts

    /// The lines of `text`, each with its own line end (the last one may have none), split on the
    /// scalar U+000A only.
    static func linesKeepingEnds(_ text: String) -> [String] {
        var lines: [String] = []
        var current = String.UnicodeScalarView()
        for s in text.unicodeScalars {
            current.append(s)
            if s.value == 0x0A {
                lines.append(String(current))
                current = String.UnicodeScalarView()
            }
        }
        if !current.isEmpty { lines.append(String(current)) }
        return lines
    }

    /// `text` with the (1-based) line `number` removed.
    static func deletingLine(_ number: Int, from text: String) throws -> String {
        var lines = linesKeepingEnds(text)
        guard (1...lines.count).contains(number) else { throw W03Failure("no line \(number)") }
        lines.remove(at: number - 1)
        return lines.joined()
    }

    /// `text` with the (1-based) line `number` replaced by `line` (and a line end).
    static func replacingLine(_ number: Int, with line: String, in text: String) throws -> String {
        var lines = linesKeepingEnds(text)
        guard (1...lines.count).contains(number) else { throw W03Failure("no line \(number)") }
        lines[number - 1] = line + "\n"
        return lines.joined()
    }

    /// `text` with `line` and a line end added at the very end.
    static func appending(_ line: String, to text: String) -> String {
        text + line + "\n"
    }

    /// Tier-file text: header on lines 1-3, one entry per line from line 4.
    static func tierText(_ tier: Tier, _ entries: [String]) -> String {
        let header = "format: 1\ntier: \(tier.rawValue)\n"
        if entries.isEmpty { return header + "entries: []\n" }
        return header + "entries:\n" + entries.map { "  - \($0)\n" }.joined()
    }

    // MARK: Fixture lists

    static let corpusNames = [
        "functions", "types", "closures", "control", "accessors", "effects", "imports", "contextual",
    ]
    /// The corpus fixtures of W03.5 (`contextual` belongs to W03.6).
    static let roleCorpusNames = [
        "functions", "types", "closures", "control", "accessors", "effects", "imports",
    ]
    static let slashNames = ["division", "keypath", "interpolation", "string-text", "comments", "regex"]
    static let stringNames = [
        "single-line", "escapes", "simple-interpolation", "nested-interpolation", "deep-nesting",
        "multi-line", "raw", "raw-two", "raw-multi-line", "empty", "slash-escape", "markers-in-text",
        "code-in-interpolation",
    ]

    /// Every `.gikh` fixture, as `<directory>/<name>`.
    static let allGikhFixtures: [String] =
        corpusNames.map { "corpus/\($0)" } + slashNames.map { "slashes/\($0)" }
        + stringNames.map { "strings/\($0)" }

    /// The files each fixture directory must contain, exactly.
    static func expectedFiles(in directory: String) -> [String] {
        switch directory {
        case "lexicon":
            return ["candidates.yaml", "canonical.yaml", "suggested.yaml"]
        case "corpus":
            var files = corpusNames.flatMap { ["\($0).gikh", "\($0).expected", "\($0).roles"] }
            files.append("contextual.keywords")
            return files.sorted()
        case "slashes":
            return slashNames.flatMap { ["\($0).gikh", "\($0).expected"] }.sorted()
        case "strings":
            return stringNames.flatMap { ["\($0).gikh", "\($0).expected"] }.sorted()
        default:
            return []
        }
    }

    static let fixtureDirectories = ["lexicon", "corpus", "slashes", "strings"]

    static var allFixtureFiles: [String] {
        fixtureDirectories.flatMap { directory in expectedFiles(in: directory).map { "\(directory)/\($0)" } }
    }

    // MARK: Roles and keywords files

    /// The text split at U+000A; it must end with exactly one line end. Returns the lines without
    /// line ends.
    static func splitLines(_ text: String, file: String) throws -> [String] {
        var lines: [String] = []
        var current = String.UnicodeScalarView()
        for s in text.unicodeScalars {
            if s.value == 0x0A {
                lines.append(String(current))
                current = String.UnicodeScalarView()
            } else {
                current.append(s)
            }
        }
        guard current.isEmpty else { throw W03Failure("\(file) does not end with a line end") }
        return lines
    }

    /// The scalars of `line` split at single U+0020, at most `parts` pieces (the last takes the rest).
    static func splitFields(_ line: String, parts: Int) -> [String] {
        var fields: [String] = []
        var current = String.UnicodeScalarView()
        for s in line.unicodeScalars {
            if s.value == 0x20, fields.count < parts - 1 {
                fields.append(String(current))
                current = String.UnicodeScalarView()
            } else {
                current.append(s)
            }
        }
        fields.append(String(current))
        return fields
    }

    static func isCommentOrEmpty(_ line: String) -> Bool {
        line.unicodeScalars.isEmpty || line.unicodeScalars.first!.value == 0x23
    }

    /// The expected name occurrences of a `.roles` file, rendered as `render(...)` renders a `NameUse`.
    static func expectedRoles(_ relative: String) throws -> [String] {
        let lines = try splitLines(try rawText(relative), file: relative)
        var result: [String] = []
        for line in lines where !isCommentOrEmpty(line) {
            let fields = splitFields(line, parts: 5)
            guard fields.count == 5, let number = Int(fields[0]) else {
                throw W03Failure("\(relative): malformed line \(fp(line))")
            }
            guard let role = NameRole(rawValue: fields[1]) else {
                throw W03Failure("\(relative): unknown role \(fp(fields[1]))")
            }
            let occurrence: NameOccurrence
            switch fields[2] {
            case "decl": occurrence = .declaration
            case "ref": occurrence = .reference
            default: throw W03Failure("\(relative): unknown occurrence \(fp(fields[2]))")
            }
            let keyword: String? = fields[3] == "-" ? nil : fields[3]
            let name = try decode(fields[4])
            guard !name.unicodeScalars.contains(where: { $0.value == 0x20 }), !name.isEmpty else {
                throw W03Failure("\(relative): bad name in line \(fp(line))")
            }
            result.append(render(line: number, role: role, occurrence: occurrence, keyword: keyword, name: name))
        }
        return result
    }

    /// The expected `ParsedModeB.keywords` of a `.keywords` file, rendered as `render(_: KeywordUse)`.
    static func expectedKeywords(_ relative: String) throws -> [String] {
        let lines = try splitLines(try rawText(relative), file: relative)
        var result: [String] = []
        for line in lines where !isCommentOrEmpty(line) {
            let fields = splitFields(line, parts: 3)
            guard fields.count == 3, let number = Int(fields[0]) else {
                throw W03Failure("\(relative): malformed line \(fp(line))")
            }
            result.append("\(number) \(fp(fields[1])) \(fp(try decode(fields[2])))")
        }
        return result
    }

    static func render(line: Int, role: NameRole, occurrence: NameOccurrence, keyword: String?, name: String) -> String {
        "\(line) \(role.rawValue) \(occurrence.rawValue) \(keyword.map { fp($0) } ?? "-") \(fp(name))"
    }

    static func render(_ use: NameUse) -> String {
        render(
            line: use.range.start.line, role: use.role, occurrence: use.occurrence,
            keyword: use.keywordSpelling, name: use.text)
    }

    static func render(_ use: KeywordUse) -> String {
        "\(use.range.start.line) \(fp(use.english)) \(fp(use.text))"
    }
}

// MARK: - Fingerprints of the W03 types

func fp(_ p: TextPosition) -> String {
    "(\(p.offset),\(p.utf8Offset),\(p.line),\(p.column))"
}

func fp(_ r: TextRange) -> String {
    "\(fp(r.start))..<\(fp(r.end))"
}

/// `TextPosition(offset:utf8Offset:line:column:)`, short.
func pos(_ offset: Int, _ utf8Offset: Int, _ line: Int, _ column: Int) -> TextPosition {
    TextPosition(offset: offset, utf8Offset: utf8Offset, line: line, column: column)
}

func fp(_ e: ModeBError) -> String {
    switch e {
    case .markerInsideToken(let marker, let position):
        return "markerInsideToken(\(fp(marker)) at \(fp(position)))"
    case .forbiddenCharacter(let scalar, let position):
        return "forbiddenCharacter(\(fp(scalar)) at \(fp(position)))"
    case .unexpectedCharacter(let scalar, let position):
        return "unexpectedCharacter(\(fp(scalar)) at \(fp(position)))"
    case .unterminatedString(let start): return "unterminatedString(\(fp(start)))"
    case .unterminatedBlockComment(let start): return "unterminatedBlockComment(\(fp(start)))"
    case .unterminatedRegex(let start): return "unterminatedRegex(\(fp(start)))"
    case .unterminatedBacktick(let start): return "unterminatedBacktick(\(fp(start)))"
    case .backslashInterpolation(let position): return "backslashInterpolation(\(fp(position)))"
    case .unrepresentableSlashParen(let position): return "unrepresentableSlashParen(\(fp(position)))"
    case .slashFormsComment(let position): return "slashFormsComment(\(fp(position)))"
    }
}

func fp(_ r: KeywordRow) -> String {
    "row(en=\(fp(r.english)) yi=\(fp(r.yiddish)) tier=\(r.tier.rawValue))"
}

func fp(_ i: KeywordIssue) -> String {
    switch i {
    case .noRow(let keyword, let reasons):
        return "noRow(\(fp(keyword)), [\(reasons.map { fp($0) }.joined(separator: ", "))])"
    case .sharedYiddish(let keyword, let yiddish, let entries):
        return "sharedYiddish(\(fp(keyword)), \(fp(yiddish)), [\(entries.map { fp($0) }.joined(separator: ", "))])"
    }
}

func fp(_ e: KeywordTableError) -> String {
    switch e {
    case .notASwiftKeyword(let entry): return "notASwiftKeyword(\(fp(entry)))"
    case .conflictingKeywordEntries(let first, let second):
        return "conflictingKeywordEntries(first: \(fp(first)), second: \(fp(second)))"
    case .duplicateYiddish(let first, let second):
        return "duplicateYiddish(first: \(fp(first)), second: \(fp(second)))"
    }
}

func fp(_ t: ModeBToken) -> String {
    "token(\(t.kind) text=\(fp(t.text)) out=\(fp(t.output)) range=\(fp(t.range)) outRange=\(t.outputUTF8Range) kw=\(fp(t.keywordSpelling)))"
}

// MARK: - Expecting errors

/// Runs `body`, which must throw exactly `expected` (every field compared, strings by scalars).
func expectModeBError<T>(
    _ expected: ModeBError,
    sourceLocation: Testing.SourceLocation = #_sourceLocation,
    _ body: () throws -> T
) {
    do {
        _ = try body()
        Issue.record("expected \(fp(expected)) but nothing was thrown", sourceLocation: sourceLocation)
    } catch let error as ModeBError {
        #expect(fp(error) == fp(expected), sourceLocation: sourceLocation)
    } catch {
        Issue.record(
            "expected \(fp(expected)) but got a different kind of error: \(error)", sourceLocation: sourceLocation)
    }
}

/// Runs `body`, which must throw exactly `expected`.
func expectTableError<T>(
    _ expected: KeywordTableError,
    sourceLocation: Testing.SourceLocation = #_sourceLocation,
    _ body: () throws -> T
) {
    do {
        _ = try body()
        Issue.record("expected \(fp(expected)) but nothing was thrown", sourceLocation: sourceLocation)
    } catch let error as KeywordTableError {
        #expect(fp(error) == fp(expected), sourceLocation: sourceLocation)
    } catch {
        Issue.record(
            "expected \(fp(expected)) but got a different kind of error: \(error)", sourceLocation: sourceLocation)
    }
}

/// An inline input in the escaped notation with the error the lexer must throw for it.
struct W03ErrorCase: Sendable, CustomTestStringConvertible {
    let name: String
    let input: String
    let expected: ModeBError
    var testDescription: String { name }
}

// MARK: - Positions (an independent oracle)

/// The `TextPosition` of every scalar boundary of `scalars` (`count + 1` positions), computed
/// from the rules of docs/mode-b-lexer.md section 2: a line ends after `\n`, after `\r\n` (one
/// line end) or after a `\r` not followed by `\n`; the column counts scalars.
func w03Positions(_ scalars: [Unicode.Scalar]) -> [TextPosition] {
    var result: [TextPosition] = []
    var utf8 = 0
    var line = 1
    var column = 1
    for index in 0...scalars.count {
        result.append(TextPosition(offset: index, utf8Offset: utf8, line: line, column: column))
        if index == scalars.count { break }
        let s = scalars[index]
        switch s.value {
        case 0x0D:
            line += 1
            column = 1
        case 0x0A:
            if index > 0, scalars[index - 1].value == 0x0D {
                // second half of a `\r\n`: the line was already counted
            } else {
                line += 1
                column = 1
            }
        default:
            column += 1
        }
        utf8 += s.value < 0x80 ? 1 : s.value < 0x800 ? 2 : s.value < 0x10000 ? 3 : 4
    }
    return result
}

// MARK: - Lexer invariants (plan section 0.8)

/// Checks, for the tokens of `lexed` (the lexing of `input`, which is decoded text):
///  - the texts concatenated are exactly the scalars of `input` (and of `lexed.source`);
///  - the outputs concatenated are exactly the scalars of `lexed.output`;
///  - the first token starts at (0, 0, 1, 1), each range starts where the previous one ends, and
///    every range equals the independently computed positions of its scalars (all four units);
///  - the output ranges are contiguous from 0 and each has the UTF-8 length of its token's output;
///  - every `.marker` token is exactly one of the five markers and has empty output; no other
///    token has empty text or empty output; a `\r` token is never followed by a `\n`.
func w03CheckInvariants(
    _ lexed: LexedModeB, input: String, _ label: String,
    sourceLocation: Testing.SourceLocation = #_sourceLocation
) {
    let inputScalars = Array(input.unicodeScalars)
    expectScalars(lexed.source, input, "\(label): source", sourceLocation: sourceLocation)

    var texts = String.UnicodeScalarView()
    var outputs = String.UnicodeScalarView()
    for token in lexed.tokens {
        texts.append(contentsOf: token.text.unicodeScalars)
        outputs.append(contentsOf: token.output.unicodeScalars)
    }
    expectScalars(String(texts), input, "\(label): concatenated token texts", sourceLocation: sourceLocation)
    expectScalars(String(outputs), lexed.output, "\(label): concatenated token outputs", sourceLocation: sourceLocation)

    let oracle = w03Positions(inputScalars)
    var offset = 0
    var outputEnd = 0
    var previousEnd = pos(0, 0, 1, 1)
    for (index, token) in lexed.tokens.enumerated() {
        let context = "\(label): token \(index) \(fp(token))"
        let count = token.text.unicodeScalars.count
        #expect(count > 0, "\(context) has empty text", sourceLocation: sourceLocation)
        guard offset + count <= inputScalars.count else {
            Issue.record("\(context) reaches past the end of the input", sourceLocation: sourceLocation)
            return
        }
        #expect(
            fp(token.range.start) == fp(previousEnd), "\(context): does not start where the previous token ends",
            sourceLocation: sourceLocation)
        #expect(
            fp(token.range.start) == fp(oracle[offset]), "\(context): wrong start, expected \(fp(oracle[offset]))",
            sourceLocation: sourceLocation)
        #expect(
            fp(token.range.end) == fp(oracle[offset + count]),
            "\(context): wrong end, expected \(fp(oracle[offset + count]))", sourceLocation: sourceLocation)
        #expect(
            token.range.end.offset - token.range.start.offset == count, "\(context): offset span",
            sourceLocation: sourceLocation)
        #expect(
            token.range.end.utf8Offset - token.range.start.utf8Offset == token.text.utf8.count,
            "\(context): utf8 span", sourceLocation: sourceLocation)
        previousEnd = token.range.end

        #expect(token.outputUTF8Range.lowerBound == outputEnd, "\(context): output range not contiguous", sourceLocation: sourceLocation)
        #expect(
            token.outputUTF8Range.upperBound - token.outputUTF8Range.lowerBound == token.output.utf8.count,
            "\(context): output range length", sourceLocation: sourceLocation)
        outputEnd = token.outputUTF8Range.upperBound

        if token.kind == .marker {
            #expect(count == 1, "\(context): a marker token is one scalar", sourceLocation: sourceLocation)
            #expect(
                token.text.unicodeScalars.allSatisfy { BidiMarker.isMarker($0) },
                "\(context): not one of the five markers", sourceLocation: sourceLocation)
            #expect(token.output.unicodeScalars.isEmpty, "\(context): a marker has empty output", sourceLocation: sourceLocation)
        } else {
            #expect(!token.output.unicodeScalars.isEmpty, "\(context): empty output", sourceLocation: sourceLocation)
        }
        if token.kind == .newline, token.text.unicodeScalars.elementsEqual(["\r"]),
            offset + count < inputScalars.count
        {
            #expect(inputScalars[offset + count].value != 0x0A, "\(context): a \\r\\n was split", sourceLocation: sourceLocation)
        }
        offset += count
    }
    #expect(offset == inputScalars.count, "\(label): tokens stop at scalar \(offset) of \(inputScalars.count)", sourceLocation: sourceLocation)
    #expect(outputEnd == lexed.output.utf8.count, "\(label): output ranges end at \(outputEnd)", sourceLocation: sourceLocation)
}
