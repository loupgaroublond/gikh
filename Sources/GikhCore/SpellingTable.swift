// The spelling table `gikh fmt` uses to rewrite recorded spelling variants to the official
// spelling (design doc, spelling rule 2). Compiled into the binary like the keyword table.
// Specification: docs/fmt-and-verify.md ("The compiled spelling table"). Tests: docs/w05-test-plan.md.

/// One recorded variant and the official spelling `gikh fmt` writes for it.
public struct SpellingRow: Hashable, Sendable {
    /// The variant, in stored form (LF §3.5).
    public var variant: String
    /// The entry's `yiddish`.
    public var official: String

    public init(variant: String, official: String) {
        self.variant = variant
        self.official = official
    }
}

public enum SpellingTableError: Error, Hashable, Sendable {
    /// Two rows with the same `variant` (exact scalars). `first` is the earlier row.
    case duplicateVariant(first: SpellingRow, second: SpellingRow)
}

/// Variant → official spelling, compared by exact Unicode scalars (never `String ==`).
public struct SpellingTable: Sendable {

    /// The rows, in the order given.
    public let rows: [SpellingRow]

    /// Row index by the variant's exact scalars.
    private let indexByVariant: [[Unicode.Scalar]: Int]

    /// False only for ``none``: the table of the build form, with which `fmt` rewrites no spelling,
    /// gives no word its final form (D-0144 item 1) and repairs nothing (D-0146 item 1).
    let isSpelling: Bool

    /// Keeps the rows in order. Throws ``SpellingTableError/duplicateVariant(first:second:)`` for
    /// the first variant (exact scalars) that appears twice.
    public init(rows: [SpellingRow]) throws(SpellingTableError) {
        var index: [[Unicode.Scalar]: Int] = [:]
        for (i, row) in rows.enumerated() {
            let key = Array(row.variant.unicodeScalars)
            if let first = index[key] { throw .duplicateVariant(first: rows[first], second: row) }
            index[key] = i
        }
        self.rows = rows
        self.indexByVariant = index
        self.isSpelling = true
    }

    private init(uncheckedRows rows: [SpellingRow], index: [[Unicode.Scalar]: Int], isSpelling: Bool = true) {
        self.rows = rows
        self.indexByVariant = index
        self.isSpelling = isSpelling
    }

    /// The empty table of the build form: `fmt` with it normalizes and places markers but rewrites
    /// no spelling, gives no word its final form and removes no invisible character from a name;
    /// it is strict, as the build is (docs/fmt-and-verify.md, "The build tools"). Every other
    /// table, `SpellingTable(rows: [])` included, is a spelling table: with it `fmt` also gives
    /// each word its final form.
    public static var none: SpellingTable { emptyTable }

    private static let emptyTable = SpellingTable(uncheckedRows: [], index: [:], isSpelling: false)

    /// For each entry of `lexicon.entries` in order, for each of its `variants` in order, the row
    /// (variant, the entry's `yiddish`), skipping a variant (exact scalars) already taken by an
    /// earlier row. Candidates never take part.
    ///
    /// An entry marked `non-final: true` gives one more row after its variants (D-0144 item 1,
    /// D-0156 item 3): (its last word typed with a final last letter, that word as the entry spells
    /// it), so that `fmt` restores the official non-final form and leaves the official form alone.
    /// The row is left out when that typing is itself a word of an entry or already a variant; the
    /// lexicon check (``LexiconCheck/nonFinalClashes(in:)``) refuses such a lexicon.
    public static func generate(from lexicon: Lexicon) -> SpellingTable {
        var rows: [SpellingRow] = []
        var index: [[Unicode.Scalar]: Int] = [:]
        // Every word an entry is written with (each word of a compound on its own).
        var officialWords = Set<[Unicode.Scalar]>()
        for entry in lexicon.entries {
            let scalars = Array(entry.yiddish.unicodeScalars)
            for range in HebrewText.wordRanges(scalars) { officialWords.insert(Array(scalars[range])) }
        }
        for entry in lexicon.entries {
            defer {
                if let word = entry.nonFinalWord {
                    let key = Array(word.typed.unicodeScalars)
                    if index[key] == nil, !officialWords.contains(key) {
                        index[key] = rows.count
                        rows.append(SpellingRow(variant: word.typed, official: word.official))
                    }
                }
            }
            for variant in entry.variants {
                let key = Array(variant.unicodeScalars)
                guard index[key] == nil else { continue }
                index[key] = rows.count
                rows.append(SpellingRow(variant: variant, official: entry.yiddish))
            }
        }
        return SpellingTable(uncheckedRows: rows, index: index)
    }

    /// The table compiled into the binary: `Generated/CompiledSpellingTable.swift`, written by
    /// `gikh lexicon --spelling-table lexicon` (its `compiledRows`).
    public static var compiled: SpellingTable { compiledTable }

    private static let compiledTable: SpellingTable = {
        do {
            return try SpellingTable(rows: compiledRows)
        } catch {
            preconditionFailure("the compiled spelling table is invalid: \(error)")
        }
    }()

    /// The official spelling of `word` if `word` is exactly (scalar for scalar) a recorded
    /// variant; otherwise nil.
    public func official(forVariant word: String) -> String? {
        official(forVariantScalars: Array(word.unicodeScalars))
    }

    func official(forVariantScalars scalars: [Unicode.Scalar]) -> String? {
        indexByVariant[scalars].map { rows[$0].official }
    }

    /// The generated Swift file, byte for byte as docs/fmt-and-verify.md ("The compiled spelling
    /// table") specifies: every scalar of both strings written as `\u{XXXX}`.
    public func swiftSource() -> String {
        func escaped(_ text: String) -> String {
            text.unicodeScalars.map { "\\u{" + ScalarName.hexDigits($0) + "}" }.joined()
        }
        var lines = [
            "// GENERATED by `gikh lexicon --spelling-table`. Do not edit.",
            "// Spelling variants and their official spellings, from the canonical and suggested tiers (docs/fmt-and-verify.md).",
            "",
            "extension SpellingTable {",
        ]
        if rows.isEmpty {
            lines.append("    static let compiledRows: [SpellingRow] = []")
        } else {
            lines.append("    static let compiledRows: [SpellingRow] = [")
            for row in rows {
                lines.append(
                    "        SpellingRow(variant: \"\(escaped(row.variant))\", official: \"\(escaped(row.official))\"),")
            }
            lines.append("    ]")
        }
        lines.append("}")
        return lines.joined(separator: "\n") + "\n"
    }
}
