// W02 skeleton: the casing round trip, English name ⇄ Yiddish name, word by word (W02.3,
// W02.4). The exact algorithm is in docs/lexicon-format.md ("Names: the casing round trip").

/// Something a conversion could not do, in the order met in the name.
public enum ConversionIssue: Hashable, Sendable {
    /// No lexicon entry for this word; it was left as written. For toYiddish: the English word
    /// as it appears in the name (`Foo`, `HTTP`). For toEnglish: the Yiddish word.
    case untranslated(word: String)
    /// More than one lexicon entry matches; the word was left as written. `candidates` are the
    /// matching entries in ``Lexicon/entries`` order.
    case ambiguous(word: String, candidates: [EntryReference])
    /// The name is outside the grammar the converter handles; the whole name was returned
    /// unchanged and no other issue is reported for it.
    case unsupportedName
}

/// The result of converting one name.
public struct NameConversion: Hashable, Sendable {
    public var text: String
    public var issues: [ConversionIssue]

    public init(text: String, issues: [ConversionIssue]) {
        self.text = text
        self.issues = issues
    }
}

/// Converts single names between English and Yiddish using lexicon words only (no namespaces,
/// no signatures: that is ``NameMap``'s job). Lookups use ``Lexicon/entries`` (canonical and
/// surviving suggested), ignore entries with no `english`, and use Swift `String` equality.
/// Inputs are not normalized or variant-rewritten here; callers do that first.
public struct NameConverter: Sendable {

    /// Entries with an `english`, by `english` and by `yiddish`, each list in entries order.
    private let byEnglish: [String: [LexiconEntry]]
    private let byYiddish: [String: [LexiconEntry]]

    public init(lexicon: Lexicon) {
        var byEnglish: [String: [LexiconEntry]] = [:]
        var byYiddish: [String: [LexiconEntry]] = [:]
        for entry in lexicon.entries {
            guard let english = entry.english else { continue }
            byEnglish[english, default: []].append(entry)
            byYiddish[entry.yiddish, default: []].append(entry)
        }
        self.byEnglish = byEnglish
        self.byYiddish = byYiddish
    }

    /// English → Yiddish.
    ///
    /// Input grammar: one or more scalars from `[A-Za-z0-9_]`. Anything else (including the
    /// empty string) returns the input unchanged with `[.unsupportedName]`.
    ///
    /// Splits on `_` into parts, splits each part into words, looks each word up, and joins
    /// them with maqaf, leading ״ and final forms, exactly as specified in
    /// docs/lexicon-format.md. Words with no entry stay English and are reported as
    /// ``ConversionIssue/untranslated(word:)``; words with several entries stay English and are
    /// reported as ``ConversionIssue/ambiguous(word:candidates:)``. A name none of whose words
    /// is translated comes back byte-identical.
    public func toYiddish(_ english: String) -> NameConversion {
        NameConversionAlgorithm.toYiddish(english) { byEnglish[$0] ?? [] }
    }

    /// Yiddish → English: the exact inverse of ``toYiddish(_:)`` on its output.
    ///
    /// For every English name `e` whose words each have exactly one entry, and whose Yiddish
    /// words each have exactly one entry, `toEnglish(toYiddish(e).text).text` is
    /// byte-identical to `e` and both issue lists are empty. Yiddish words with no entry (or
    /// several) stay as written and are reported. Input outside the Yiddish name grammar in
    /// docs/lexicon-format.md returns unchanged with `[.unsupportedName]`.
    public func toEnglish(_ yiddish: String) -> NameConversion {
        NameConversionAlgorithm.toEnglish(yiddish) { byYiddish[$0] ?? [] }
    }
}
