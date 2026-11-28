// Shared helpers for the locked W02 tests.
//
// Design rules (see docs/w02-test-plan.md, section 0):
//  * Yiddish text is never compared with `String ==`: Swift treats canonically equivalent
//    strings as equal ("\u{FB2E}" == "\u{05D0}\u{05B7}"). Every comparison goes through the
//    Unicode scalars, either with `expectScalars` or through the fingerprints (`fp`) below,
//    which render every string as its scalar values.
//  * Pointed letters, presentation forms and invisible characters are written as `\u{...}`
//    in Swift and `\u....` in double-quoted YAML. Nothing here strips, trims or normalizes
//    anything before a comparison.

import Foundation
import Testing
import GikhCore
import struct GikhCore.SourceLocation

/// `GikhCore.SourceLocation`, under a name that does not clash with `Testing.SourceLocation`.
typealias Loc = SourceLocation

// MARK: - Fixtures

enum W02 {
    /// `Tests/Fixtures/W02`, located from this file.
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/W02")
        .standardizedFileURL

    static func fixtureURL(_ relative: String) -> URL {
        fixturesDirectory.appending(path: relative)
    }

    /// The text of a fixture file, read as UTF-8 without any processing.
    static func text(_ relative: String) throws -> String {
        try String(contentsOf: fixtureURL(relative), encoding: .utf8)
    }

    /// A fixture file as a `SourceText` labelled with its bare file name.
    static func source(_ relative: String) throws -> SourceText {
        SourceText(text: try text(relative), file: fixtureURL(relative).lastPathComponent)
    }

    /// Loads a fixture lexicon directory (`words` or `tiers`) from its three files.
    static func lexicon(_ directory: String) throws -> Lexicon {
        try Lexicon.load(
            canonical: try source("\(directory)/canonical.yaml"),
            suggested: try source("\(directory)/suggested.yaml"),
            candidates: try source("\(directory)/candidates.yaml"))
    }

    /// A valid, empty tier file labelled `<tier>.yaml`.
    static func emptyTier(_ tier: Tier) -> SourceText {
        SourceText(text: "format: 1\ntier: \(tier.rawValue)\nentries: []\n", file: "\(tier.rawValue).yaml")
    }

    /// Tier-file text: header on lines 1-3, one entry per line from line 4.
    static func tierText(_ tier: Tier, _ entries: [String]) -> String {
        let header = "format: 1\ntier: \(tier.rawValue)\n"
        if entries.isEmpty { return header + "entries: []\n" }
        return header + "entries:\n" + entries.map { "  - \($0)\n" }.joined()
    }

    /// Project-dictionary text: header on lines 1-2, one entry per line from line 3.
    static func projectText(_ entries: [String]) -> String {
        if entries.isEmpty { return "format: 1\nnames: []\n" }
        return "format: 1\nnames:\n" + entries.map { "  - \($0)\n" }.joined()
    }

    /// Loads `text` in the role of `role`, the other tiers being valid and empty.
    /// `label` is the label of the text under test.
    static func load(_ role: Tier, _ text: String, label: String = "t.yaml") throws(GikhError) -> Lexicon {
        let under = SourceText(text: text, file: label)
        switch role {
        case .canonical:
            return try Lexicon.load(canonical: under, suggested: emptyTier(.suggested))
        case .suggested:
            return try Lexicon.load(canonical: emptyTier(.canonical), suggested: under)
        case .candidates:
            return try Lexicon.load(
                canonical: emptyTier(.canonical), suggested: emptyTier(.suggested), candidates: under)
        }
    }
}

// MARK: - Scalars

/// The Unicode scalar values of `s`.
func scalars(_ s: String) -> [UInt32] { s.unicodeScalars.map(\.value) }

/// A string made of exactly the given scalar values.
func str(_ values: UInt32...) -> String { str(values) }

func str(_ values: [UInt32]) -> String {
    var s = String.UnicodeScalarView()
    for v in values { s.append(Unicode.Scalar(v)!) }
    return String(s)
}

func hexScalars(_ s: String) -> String {
    s.unicodeScalars.map { String($0.value, radix: 16, uppercase: true) }.joined(separator: " ")
}

/// Exact comparison of two strings by their scalars (never `String ==`).
func expectScalars(
    _ actual: String, _ expected: String, _ context: String = "",
    sourceLocation: Testing.SourceLocation = #_sourceLocation
) {
    let a = scalars(actual)
    let e = scalars(expected)
    #expect(
        a == e,
        "\(context) scalars differ: got [\(hexScalars(actual))], expected [\(hexScalars(expected))]",
        sourceLocation: sourceLocation)
}

func expectScalars(
    _ actual: String, _ expected: [UInt32], _ context: String = "",
    sourceLocation: Testing.SourceLocation = #_sourceLocation
) {
    expectScalars(actual, str(expected), context, sourceLocation: sourceLocation)
}

// MARK: - Fingerprints (exact, scalar-based renderings of values)

func fp(_ s: String) -> String { "\u{AB}\(s)\u{BB}<\(hexScalars(s))>" }

func fp(_ s: String?) -> String { s.map { fp($0) } ?? "nil" }

func fp(_ s: Unicode.Scalar) -> String { "U+" + String(s.value, radix: 16, uppercase: true) }

func fp(_ l: Loc) -> String { "\(l.file):\(l.line)" }

func fp(_ l: Loc?) -> String { l.map { fp($0) } ?? "nil" }

func fp(_ r: EntryReference) -> String {
    "ref(\(r.tier.rawValue) \(fp(r.location)) yi=\(fp(r.yiddish)) en=\(fp(r.english)) sense=\(fp(r.sense)))"
}

func fp(_ s: Signature) -> String {
    "sig(\(fp(s.baseName)) labels=" + (s.argumentLabels.map { "[" + $0.map { fp($0) }.joined(separator: ", ") + "]" } ?? "nil") + ")"
}

func fp(_ e: DictionaryEntry) -> String {
    "dict\(e.dictionary.rawValue)(ns=\(fp(e.namespace.path)) en=\(fp(e.english)) yi=\(fp(e.yiddish)) at \(fp(e.location)))"
}

func fp(_ p: ValueProblem) -> String {
    switch p {
    case .empty: return "empty"
    case .notStoredForm(let storedForm): return "notStoredForm(\(fp(storedForm)))"
    case .disallowedCharacter(let offset, let scalar): return "disallowedCharacter(\(offset), \(fp(scalar)))"
    case .wrongFinalForms(let expected): return "wrongFinalForms(\(fp(expected)))"
    case .invalidEnglishWord: return "invalidEnglishWord"
    case .keywordNeedsLowerCaseEnglish: return "keywordNeedsLowerCaseEnglish"
    case .variantIsOfficialSpelling: return "variantIsOfficialSpelling"
    case .duplicateVariant: return "duplicateVariant"
    case .unknownOrigin(let value): return "unknownOrigin(\(fp(value)))"
    }
}

func fp(_ e: GikhError) -> String {
    switch e {
    case .formatCharacterInName(let name, let offset, let scalar):
        return "formatCharacterInName(name=\(fp(name)), offset=\(offset), scalar=\(fp(scalar)))"
    case .fileUnreadable(let path): return "fileUnreadable(\(path))"
    case .yamlSyntax(let file, _, _): return "yamlSyntax(file=\(file))"
    case .notAMapping(let l): return "notAMapping(\(fp(l)))"
    case .unsupportedFormat(let file, let found): return "unsupportedFormat(file=\(file), found=\(found ?? "nil"))"
    case .tierMismatch(let file, let expected, let found):
        return "tierMismatch(file=\(file), expected=\(expected.rawValue), found=\(found ?? "nil"))"
    case .unknownKey(let l, let key): return "unknownKey(\(fp(l)), \(key))"
    case .missingKey(let l, let key): return "missingKey(\(fp(l)), \(key))"
    case .wrongType(let l, let key, let kind): return "wrongType(\(fp(l)), \(key), \(kind.rawValue))"
    case .invalidValue(let l, let key, let problem): return "invalidValue(\(fp(l)), \(key), \(fp(problem)))"
    case .duplicateSense(let a, let b): return "duplicateSense(\(fp(a)), \(fp(b)))"
    case .variantConflict(let variant, let a, let b):
        return "variantConflict(\(fp(variant)), \(fp(a)), \(fp(b)))"
    case .invalidSignature(let text, let l): return "invalidSignature(\(fp(text)), \(fp(l)))"
    case .invalidNamespace(let text, let l): return "invalidNamespace(\(fp(text)), \(fp(l)))"
    case .signatureShapeMismatch(let entry): return "signatureShapeMismatch(\(fp(entry)))"
    case .duplicateYiddishName(let ns, let a, let b):
        return "duplicateYiddishName(\(fp(ns.path)), \(fp(a)), \(fp(b)))"
    case .duplicateEnglishName(let ns, let a, let b):
        return "duplicateEnglishName(\(fp(ns.path)), \(fp(a)), \(fp(b)))"
    }
}

func fp(_ c: TierConflict) -> String {
    "conflict(\(c.kind), canonical=\(fp(c.canonical)), suggested=\(fp(c.suggested)))"
}

func fp(_ m: MissingWord) -> String {
    "missing(\(fp(m.word)), usedBy=[\(m.usedBy.map { fp($0) }.joined(separator: ", "))])"
}

func fp(_ i: ConversionIssue) -> String {
    switch i {
    case .untranslated(let word): return "untranslated(\(fp(word)))"
    case .ambiguous(let word, let candidates):
        return "ambiguous(\(fp(word)), [\(candidates.map { fp($0) }.joined(separator: ", "))])"
    case .unsupportedName: return "unsupportedName"
    }
}

func fp(_ n: NameConversion) -> String {
    "conversion(text=\(fp(n.text)), issues=[\(n.issues.map { fp($0) }.joined(separator: ", "))])"
}

func fp(_ r: VariantRewrite) -> String {
    "rewrite(variant=\(fp(r.variant)), official=\(fp(r.official)), offset=\(r.scalarOffset))"
}

func fp(_ e: LexiconEntry) -> String {
    "entry(\(e.tier.rawValue) \(fp(e.location)) yi=\(fp(e.yiddish)) en=\(fp(e.english)) sense=\(fp(e.sense)) note=\(fp(e.note)) keyword=\(e.keyword) variants=[\(e.variants.map { fp($0) }.joined(separator: ", "))])"
}

func fp(_ c: CandidateEntry) -> String {
    "candidate(\(fp(c.location)) yi=\(fp(c.yiddish)) en=\(fp(c.english)) sense=\(fp(c.sense)) note=\(fp(c.note)) origin=\(c.origin.rawValue) register=\(fp(c.register)) etymology=\(fp(c.etymology)) alternatives=[\(c.alternatives.map { fp($0) }.joined(separator: ", "))])"
}

func fps<T>(_ values: [T], _ render: (T) -> String) -> [String] { values.map(render) }

// MARK: - Expecting errors

/// Runs `body`, which must throw exactly `expected` (compared field by field, with every
/// string compared by its scalars).
func expectError<T>(
    _ expected: GikhError,
    sourceLocation: Testing.SourceLocation = #_sourceLocation,
    _ body: () throws -> T
) {
    do {
        _ = try body()
        Issue.record("expected \(fp(expected)) but nothing was thrown", sourceLocation: sourceLocation)
    } catch let error as GikhError {
        #expect(fp(error) == fp(expected), sourceLocation: sourceLocation)
    } catch {
        Issue.record("expected \(fp(expected)) but got a different kind of error: \(error)", sourceLocation: sourceLocation)
    }
}

/// Runs `body` and returns the `GikhError` it threw, or nil if it did not throw. Any other
/// kind of error is recorded as a failure.
func thrownError<T>(
    sourceLocation: Testing.SourceLocation = #_sourceLocation,
    _ body: () throws -> T
) -> GikhError? {
    do {
        _ = try body()
        return nil
    } catch let error as GikhError {
        return error
    } catch {
        Issue.record("unexpected error type: \(error)", sourceLocation: sourceLocation)
        return nil
    }
}

// MARK: - Reference builders

/// `EntryReference` in a fixture or inline file.
func ref(_ tier: Tier, _ file: String, _ line: Int, _ yiddish: String, _ english: String?, _ sense: String? = nil)
    -> EntryReference
{
    EntryReference(
        tier: tier, location: Loc(file: file, line: line), yiddish: yiddish, english: english, sense: sense)
}

/// `P(file, line, ns, en, yi)` of the test plan: a project-dictionary entry.
func projectEntry(_ file: String, _ line: Int, _ ns: String, _ en: String, _ yi: String) throws(GikhError)
    -> DictionaryEntry
{
    DictionaryEntry(
        dictionary: .project, namespace: Namespace(ns), english: try Signature(parsing: en),
        yiddish: try Signature(parsing: yi), location: Loc(file: file, line: line))
}

/// An entry without a location, for dictionaries 2 and 5 built by hand.
func plainEntry(_ kind: DictionaryKind, _ ns: String, _ en: String, _ yi: String) throws(GikhError)
    -> DictionaryEntry
{
    DictionaryEntry(
        dictionary: kind, namespace: Namespace(ns), english: try Signature(parsing: en),
        yiddish: try Signature(parsing: yi), location: nil)
}

// MARK: - Word splitting (an independent oracle for the tests)

enum YiddishOracle {
    static func isLetter(_ s: Unicode.Scalar) -> Bool {
        (0x05D0...0x05EA).contains(s.value) || (0x05F0...0x05F2).contains(s.value)
    }

    /// A Hebrew mark: U+0591...U+05C7 with a non-zero combining class (maqaf 05BE, paseq 05C0,
    /// sof pasuq 05C3 and 05C6 have class 0).
    static func isMark(_ s: Unicode.Scalar) -> Bool {
        (0x0591...0x05C7).contains(s.value) && ![0x05BE, 0x05C0, 0x05C3, 0x05C6].contains(s.value)
    }

    static let gershayim: Unicode.Scalar = "\u{05F4}"

    /// Words as defined in docs/lexicon-format.md 2.4: maximal runs of letters and marks, with
    /// a gershayim that has a letter or mark right before it and a letter right after it.
    static func words(in text: String) -> [String] {
        let sc = Array(text.unicodeScalars)
        var result: [String] = []
        var current = String.UnicodeScalarView()
        var i = 0
        func flush() {
            if !current.isEmpty { result.append(String(current)) }
            current = String.UnicodeScalarView()
        }
        while i < sc.count {
            let s = sc[i]
            if isLetter(s) || isMark(s) {
                current.append(s)
            } else if s == gershayim, i > 0, isLetter(sc[i - 1]) || isMark(sc[i - 1]),
                i + 1 < sc.count, isLetter(sc[i + 1]), !current.isEmpty
            {
                current.append(s)
            } else {
                flush()
            }
            i += 1
        }
        flush()
        return result
    }

    /// True if no final letter ך ם ן ף ץ occurs except as the last letter of the word, and the
    /// last letter is never a bare כ מ נ פ צ (with no mark after it).
    static func hasCorrectFinalForms(_ word: String) -> Bool {
        let sc = Array(word.unicodeScalars)
        let lettersAt = sc.indices.filter { isLetter(sc[$0]) }
        guard let last = lettersAt.last else { return true }
        let finals: Set<UInt32> = [0x05DA, 0x05DD, 0x05DF, 0x05E3, 0x05E5]
        let nonFinals: Set<UInt32> = [0x05DB, 0x05DE, 0x05E0, 0x05E4, 0x05E6]
        for idx in lettersAt where idx != last && finals.contains(sc[idx].value) { return false }
        let hasMarkAfterLast = last + 1 < sc.count && isMark(sc[last + 1])
        if nonFinals.contains(sc[last].value) && !hasMarkAfterLast { return false }
        return true
    }
}

// MARK: - Lexicon entry builder

/// The expected `LexiconEntry` of a fixture file, whose label is `<tier>.yaml`.
func lexEntry(
    _ tier: Tier, _ line: Int, _ yiddish: String, _ english: String?, sense: String? = nil,
    note: String = "placeholder", keyword: Bool = false, variants: [String] = []
) -> LexiconEntry {
    LexiconEntry(
        tier: tier, location: Loc(file: "\(tier.rawValue).yaml", line: line), yiddish: yiddish,
        english: english, sense: sense, note: note, keyword: keyword, variants: variants)
}

/// Loads canonical and suggested entry lines (one flow-style entry per line, from line 4),
/// labelled `canonical.yaml` and `suggested.yaml`.
func loadBoth(_ canonical: [String], _ suggested: [String]) throws(GikhError) -> Lexicon {
    try Lexicon.load(
        canonical: SourceText(text: W02.tierText(.canonical, canonical), file: "canonical.yaml"),
        suggested: SourceText(text: W02.tierText(.suggested, suggested), file: "suggested.yaml"))
}
