// W05 skeleton: `gikh verify` — fmt form plus a byte-exact B→C→B, per file.
// Specification: docs/fmt-and-verify.md ("gikh verify"). Tests: docs/w05-test-plan.md.

/// One problem `verify` found in a file.
public struct VerifyProblem: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        /// The lexer refused the file (any error but a marker inside a token). Nothing else is
        /// checked.
        case unreadable(ModeBError)
        /// A bidi marker inside a token.
        case markerInsideToken(Unicode.Scalar)
        /// A presentation form in a code word.
        case presentationForm(scalar: Unicode.Scalar, storedForm: [Unicode.Scalar])
        /// A letter in a code word whose marks are not in canonical order.
        case markOrder
        /// A recorded variant in a code word.
        case spellingVariant(variant: String, official: String)
        /// The file has no marker in code, and its fmt form has some.
        case noMarkers
        /// The markers between two code tokens are not fmt's (at most one per line).
        case misplacedMarkers(found: [Unicode.Scalar], expected: [Unicode.Scalar])
        /// B→C→B does not give the file back: the first non-marker token that differs.
        case roundTripChanges(from: String, to: String)
        case bToCFailed(BToCError)
        case cToBFailed(CToBError)
    }

    public var kind: Kind
    /// Where in the file (``TextPosition/line`` and ``TextPosition/column`` are printed).
    public var position: TextPosition

    public init(kind: Kind, position: TextPosition) {
        self.kind = kind
        self.position = position
    }

    /// The exact message of docs/fmt-and-verify.md §6.2 (printed after `<file>:<line>:<column>: `).
    public var message: String {
        fatalError("unimplemented: W05")
    }
}

/// Checks files against the tables the build would use.
public struct Verifier: Sendable {
    public var keywords: KeywordTable
    public var spellings: SpellingTable
    public var fallbacks: FallbackTable

    public init(keywords: KeywordTable, spellings: SpellingTable, fallbacks: FallbackTable) {
        self.keywords = keywords
        self.spellings = spellings
        self.fallbacks = fallbacks
    }

    /// Every problem of one file, ordered by position and then by the order of
    /// ``VerifyProblem/Kind``'s cases (docs/fmt-and-verify.md §6.1). Empty for fmt output.
    /// `gikhPath` is passed to B→C as is.
    public func verify(_ text: String, gikhPath: String) -> [VerifyProblem] {
        fatalError("unimplemented: W05")
    }
}
