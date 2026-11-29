// W05 skeleton: the spelling table `gikh fmt` uses to rewrite recorded spelling variants to the
// official spelling (design doc, spelling rule 2). Compiled into the binary like the keyword table.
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

    /// Keeps the rows in order. Throws ``SpellingTableError/duplicateVariant(first:second:)`` for
    /// the first variant (exact scalars) that appears twice.
    public init(rows: [SpellingRow]) throws(SpellingTableError) {
        fatalError("unimplemented: W05")
    }

    /// The empty table: `fmt` with it normalizes and places markers but rewrites no spelling. It
    /// defines build form (docs/fmt-and-verify.md, "The build tools").
    public static var none: SpellingTable {
        fatalError("unimplemented: W05")
    }

    /// For each entry of `lexicon.entries` in order, for each of its `variants` in order, the row
    /// (variant, the entry's `yiddish`), skipping a variant (exact scalars) already taken by an
    /// earlier row. Candidates never take part.
    public static func generate(from lexicon: Lexicon) -> SpellingTable {
        fatalError("unimplemented: W05")
    }

    /// The table compiled into the binary: `Generated/CompiledSpellingTable.swift`, written by
    /// `gikh lexicon --spelling-table lexicon` (its `compiledRows`).
    public static var compiled: SpellingTable {
        fatalError("unimplemented: W05")
    }

    /// The official spelling of `word` if `word` is exactly (scalar for scalar) a recorded
    /// variant; otherwise nil.
    public func official(forVariant word: String) -> String? {
        fatalError("unimplemented: W05")
    }

    /// The generated Swift file, byte for byte as docs/fmt-and-verify.md ("The compiled spelling
    /// table") specifies: every scalar of both strings written as `\u{XXXX}`.
    public func swiftSource() -> String {
        fatalError("unimplemented: W05")
    }
}
