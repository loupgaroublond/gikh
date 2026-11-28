// W03 skeleton: the keyword table (dictionary 1), generated from the lexicon.
// Specification: docs/mode-b-lexer.md ("The keyword table"). Test plan: docs/w03-test-plan.md.

/// Every Swift keyword spelling the table can hold, in table order. A keyword in this list gets a
/// row when the lexicon covers its words; nothing outside this list ever does.
///
/// Groups, in order: the Swift reference's keywords used in declarations, in statements, in
/// expressions and types (duplicates of earlier groups left out), the `#` keywords, the
/// contextual keywords the reference lists, and keywords added by Swift 5.5–6.2 that the
/// reference's list does not name. Deliberately absent (docs/mode-b-lexer.md, "Which spellings are
/// keywords"): `_`; `#file`, `#line`, `#function` and the other `#` names that are macros in
/// Swift 6; attribute names (`escaping`, `main`, …); `getter`/`setter` inside `#selector`;
/// `@available` arguments; underscored keywords.
public enum SwiftKeywords {
    public static let all: [String] = [
        // Declarations
        "associatedtype", "borrowing", "class", "consuming", "deinit", "enum", "extension",
        "fileprivate", "func", "import", "init", "inout", "internal", "let", "nonisolated", "open",
        "operator", "precedencegroup", "private", "protocol", "public", "rethrows", "static",
        "struct", "subscript", "typealias", "var",
        // Statements
        "break", "case", "catch", "continue", "default", "defer", "do", "else", "fallthrough", "for",
        "guard", "if", "in", "repeat", "return", "switch", "throw", "where", "while",
        // Expressions and types
        "Any", "as", "await", "false", "is", "nil", "self", "Self", "super", "throws", "true", "try",
        // `#` keywords
        "#available", "#colorLiteral", "#else", "#elseif", "#endif", "#fileLiteral", "#if",
        "#imageLiteral", "#keyPath", "#selector", "#sourceLocation", "#unavailable",
        // Contextual keywords listed by the Swift reference
        "associativity", "async", "convenience", "didSet", "dynamic", "final", "get", "indirect",
        "infix", "lazy", "left", "mutating", "none", "nonmutating", "optional", "override",
        "package", "postfix", "precedence", "prefix", "Protocol", "required", "right", "set",
        "some", "Type", "unowned", "weak", "willSet",
        // Keywords from Swift 5.5–6.2 missing from the reference's list
        "actor", "any", "assignment", "consume", "copy", "discard", "distributed", "each",
        "higherThan", "isolated", "lowerThan", "macro", "nonsending", "safe", "sending", "unsafe",
    ]
}

/// One row of the keyword table: a Swift keyword spelling and its Yiddish spelling.
public struct KeywordRow: Hashable, Sendable {
    /// Exactly as in ``SwiftKeywords/all``: `func`, `willSet`, `Self`, `#if`.
    public var english: String
    /// The Yiddish spelling in stored form: `#` (if `english` has one) followed by the Yiddish
    /// name built from the lexicon's words (docs/mode-b-lexer.md, "Rows").
    public var yiddish: String
    /// `.canonical` if every lexicon entry used for the row is canonical, otherwise `.suggested`.
    public var tier: Tier

    public init(english: String, yiddish: String, tier: Tier) {
        self.english = english
        self.yiddish = yiddish
        self.tier = tier
    }
}

/// Something about the lexicon's keyword coverage that is reported, not thrown.
public enum KeywordIssue: Hashable, Sendable {
    /// `keyword` has no row. `reasons` are the ``ConversionIssue``s the name conversion reported
    /// for it, in word order (`.untranslated(word:)` with the English word, or
    /// `.ambiguous(word:candidates:)`).
    case noRow(keyword: String, reasons: [ConversionIssue])
    /// The row for `keyword` has Yiddish `yiddish`, which is also the `yiddish` of the lexicon
    /// entries in `entries` (in ``Lexicon/entries`` order), none of which is the entry the row was
    /// built from. In Mode B those words then behave like the keyword (docs/mode-b-lexer.md).
    case sharedYiddish(keyword: String, yiddish: String, entries: [EntryReference])
}

/// What can make the keyword table impossible to build.
public enum KeywordTableError: Error, Hashable, Sendable {
    /// An entry with `keyword: true` whose `english` is not one of the all-lower-case spellings in
    /// ``SwiftKeywords/all``.
    case notASwiftKeyword(EntryReference)
    /// Two entries with `keyword: true` have the same `english` (different senses). `first` is
    /// earlier in ``Lexicon/entries``.
    case conflictingKeywordEntries(first: EntryReference, second: EntryReference)
    /// Two rows have the same Yiddish spelling (exact scalars). `first` is the earlier row in
    /// ``SwiftKeywords/all`` order.
    case duplicateYiddish(first: KeywordRow, second: KeywordRow)
}

/// The result of ``KeywordTable/generate(from:)``.
public struct KeywordTableBuild: Sendable {
    public var table: KeywordTable
    /// In ``SwiftKeywords/all`` order of the keyword concerned; at most one issue per keyword.
    public var issues: [KeywordIssue]

    public init(table: KeywordTable, issues: [KeywordIssue]) {
        self.table = table
        self.issues = issues
    }
}

/// Dictionary 1: Swift keyword spellings ⇄ Yiddish spellings.
///
/// Lookups compare **exact Unicode scalars**, never Swift `String` equality, so a presentation
/// form or another mark order does not match (task 0029).
public struct KeywordTable: Sendable {

    /// The rows, in ``SwiftKeywords/all`` order.
    public let rows: [KeywordRow]

    /// Row index by exact Yiddish scalars, and by English spelling.
    private let indexByYiddish: [[Unicode.Scalar]: Int]
    private let indexByEnglish: [String: Int]

    /// Builds a table from rows, checking only that no two rows share an `english` or a `yiddish`
    /// (exact scalars). Throws ``KeywordTableError/duplicateYiddish(first:second:)`` for the first
    /// Yiddish clash in row order. Rows are kept in the order given. (A repeated `english` is a
    /// programming error: `precondition`.)
    public init(rows: [KeywordRow]) throws(KeywordTableError) {
        var byYiddish: [[Unicode.Scalar]: Int] = [:]
        var byEnglish: [String: Int] = [:]
        for (index, row) in rows.enumerated() {
            let key = Array(row.yiddish.unicodeScalars)
            if let first = byYiddish[key] {
                throw .duplicateYiddish(first: rows[first], second: row)
            }
            precondition(byEnglish[row.english] == nil, "two keyword rows for \(row.english)")
            byYiddish[key] = index
            byEnglish[row.english] = index
        }
        self.rows = rows
        self.indexByYiddish = byYiddish
        self.indexByEnglish = byEnglish
    }

    /// Generates the table from a loaded lexicon (docs/mode-b-lexer.md, "The keyword table"):
    ///
    /// 1. Every entry of `lexicon.entries` with `keyword: true`, in order: its `english` must be an
    ///    all-lower-case spelling in ``SwiftKeywords/all``, else
    ///    ``KeywordTableError/notASwiftKeyword(_:)``; no earlier such entry may have the same
    ///    `english`, else ``KeywordTableError/conflictingKeywordEntries(first:second:)``.
    /// 2. For each spelling K of ``SwiftKeywords/all``: E is K without a leading `#`. E is
    ///    converted with the casing round trip of docs/lexicon-format.md §5.1, except that a word
    ///    is looked up among the entries with `keyword: true` for that English word first, and only
    ///    if there is none among all entries for it. If every word converts, the row is
    ///    (K, `#`-if-K-has-one + the Yiddish, tier); otherwise K gets a
    ///    ``KeywordIssue/noRow(keyword:reasons:)``.
    /// 3. Rows go through ``init(rows:)`` (duplicate Yiddish throws).
    /// 4. ``KeywordIssue/sharedYiddish(keyword:yiddish:entries:)`` is reported for each row whose
    ///    Yiddish equals (exact scalars) the `yiddish` of other entries.
    ///
    /// Candidates never take part. Only `lexicon.entries` is read.
    public static func generate(from lexicon: Lexicon) throws(KeywordTableError) -> KeywordTableBuild {
        try KeywordTableGenerator.generate(from: lexicon)
    }

    /// The English spelling whose Yiddish is exactly `yiddish` (scalar comparison), or nil.
    public func english(forYiddish yiddish: String) -> String? {
        indexByYiddish[Array(yiddish.unicodeScalars)].map { rows[$0].english }
    }

    /// The Yiddish spelling of the keyword spelled exactly `english`, or nil.
    public func yiddish(forEnglish english: String) -> String? {
        // English spellings are ASCII; compare scalars anyway so no equivalence rule applies.
        guard let index = indexByEnglish[english],
            rows[index].english.unicodeScalars.elementsEqual(english.unicodeScalars)
        else { return nil }
        return rows[index].yiddish
    }

    /// The row whose Yiddish is exactly `scalars`, or nil.
    func row(forYiddishScalars scalars: [Unicode.Scalar]) -> KeywordRow? {
        indexByYiddish[scalars].map { rows[$0] }
    }

    /// Dictionary 1 as data, one entry per row in row order: `dictionary: .keywords`,
    /// `namespace: .keywords`, `english: Signature(baseName: row.english, argumentLabels: nil)`,
    /// `yiddish: Signature(baseName: row.yiddish, argumentLabels: nil)`, `location: nil`.
    /// Supersedes ``Lexicon/keywordEntries`` as what callers pass to ``LexiconCheck`` and
    /// ``NameMap``.
    public var dictionaryEntries: [DictionaryEntry] {
        rows.map { row in
            DictionaryEntry(
                dictionary: .keywords, namespace: .keywords,
                english: Signature(baseName: row.english, argumentLabels: nil),
                yiddish: Signature(baseName: row.yiddish, argumentLabels: nil), location: nil)
        }
    }

    /// The Swift source of the compiled table, byte for byte as specified in
    /// docs/mode-b-lexer.md ("The compiled table"): a fixed header, then one
    /// `KeywordRow(english:yiddish:tier:)` line per row with every Yiddish scalar written as a
    /// `\u{XXXX}` escape. Deterministic: the same rows always give the same bytes.
    public func swiftSource() -> String {
        var lines = [
            "// GENERATED by `gikh lexicon --keyword-table`. Do not edit.",
            "// Dictionary 1, built from the canonical and suggested tiers (docs/mode-b-lexer.md).",
            "",
            "extension KeywordTable {",
        ]
        if rows.isEmpty {
            lines.append("    static let compiledRows: [KeywordRow] = []")
        } else {
            lines.append("    static let compiledRows: [KeywordRow] = [")
            for row in rows {
                let escaped = row.yiddish.unicodeScalars.map { scalar -> String in
                    let hex = String(scalar.value, radix: 16, uppercase: true)
                    return "\\u{" + String(repeating: "0", count: max(0, 4 - hex.count)) + hex + "}"
                }.joined()
                lines.append(
                    "        KeywordRow(english: \"\(row.english)\", yiddish: \"\(escaped)\", tier: .\(row.tier.rawValue)),")
            }
            lines.append("    ]")
        }
        lines.append("}")
        return lines.joined(separator: "\n") + "\n"
    }

    /// The table compiled into the binary from `lexicon/` (the generated file
    /// `Sources/GikhCore/Generated/CompiledKeywordTable.swift`, written by
    /// `gikh lexicon --keyword-table lexicon`). This is what B→C uses.
    public static var compiled: KeywordTable {
        compiledTable
    }

    private static let compiledTable: KeywordTable = {
        do {
            return try KeywordTable(rows: compiledRows)
        } catch {
            preconditionFailure("the compiled keyword table is invalid: \(error)")
        }
    }()
}
