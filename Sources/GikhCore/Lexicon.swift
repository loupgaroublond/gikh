// W02 skeleton: the lexicon (three tiers of words) and its loader.
// Specification: docs/lexicon-format.md. Test plan: docs/w02-test-plan.md.
// The implementation reads YAML with Yams; the implementer adds the Yams dependency.

import Foundation

/// The three tiers of the lexicon.
public enum Tier: String, Hashable, Sendable, CaseIterable {
    /// Only the user writes it. Always wins.
    case canonical
    /// Agents' placeholders, used where no canonical word exists.
    case suggested
    /// Open options. Loaded and validated, never used for translation.
    case candidates
}

/// How an English word is capitalized, inferred from the spelling of `english`
/// (docs/lexicon-format.md, "English casing").
public enum EnglishCasing: Hashable, Sendable {
    /// `english` is all lower-case ASCII letters (`session`, `id`, `url`, `x`). In a name it is
    /// written lower case where it starts a name without ״, or follows digits with no maqaf;
    /// otherwise capitalized (`Session`).
    case word
    /// `english` is two or more upper-case ASCII letters (`URL`, `HTTPS`). Always written
    /// exactly as stored.
    case acronym
}

/// A YAML text and the label used for it in locations and errors.
public struct SourceText: Hashable, Sendable {
    /// The YAML document.
    public var text: String
    /// Label for ``SourceLocation/file`` (a path, or any name a test chooses).
    public var file: String

    public init(text: String, file: String) {
        self.text = text
        self.file = file
    }
}

/// One sense in the canonical or suggested tier.
public struct LexiconEntry: Hashable, Sendable {
    public var tier: Tier
    /// The line of the entry's `-`.
    public var location: SourceLocation
    /// The official spelling, stored form, final forms correct: one word, or the words of a
    /// compound joined by maqaf, which together stand for the one English word (D-0144 item 2).
    public var yiddish: String
    /// The English word, whose spelling records its casing; nil for a Yiddish-only entry.
    public var english: String?
    /// Short tag that tells senses of one English word apart; required when `english` is nil.
    public var sense: String?
    /// Which meaning is meant.
    public var note: String
    /// True if `english` is (also) a Swift keyword spelled exactly that way.
    public var keyword: Bool
    /// Recorded alternative spellings, rewritten to `yiddish` by ``VariantRewriter``.
    public var variants: [String]
    /// True for an entry marked `non-final: true`: its last letter is a bare כ מ נ פ צ on purpose
    /// and is written so everywhere (D-0144 item 1).
    public var nonFinal: Bool

    public init(
        tier: Tier, location: SourceLocation, yiddish: String, english: String?, sense: String?,
        note: String, keyword: Bool, variants: [String], nonFinal: Bool = false
    ) {
        self.tier = tier
        self.location = location
        self.yiddish = yiddish
        self.english = english
        self.sense = sense
        self.note = note
        self.keyword = keyword
        self.variants = variants
        self.nonFinal = nonFinal
    }

    /// For an entry marked non-final: its last word (the whole word, unless the entry is a
    /// compound) as it is spelled, and as a person types it who gives the last letter its final
    /// form. `gikh fmt` rewrites `typed` to `official`. Nil for an unmarked entry.
    public var nonFinalWord: (typed: String, official: String)? {
        guard nonFinal else { return nil }
        let all = Array(yiddish.unicodeScalars)
        let word = Array(all[((all.lastIndex(of: Orthography.maqaf) ?? -1) + 1)...])
        guard let last = word.last, let final = Orthography.nonFinalToFinal[last.value] else { return nil }
        var typed = word
        typed[typed.count - 1] = Unicode.Scalar(final)!
        return (HebrewText.string(typed), HebrewText.string(word))
    }

    /// `.word` or `.acronym` according to `english`; nil when `english` is nil.
    public var casing: EnglishCasing? {
        english.flatMap(LexiconRules.casing(ofEnglish:))
    }

    /// This entry as an ``EntryReference``.
    public var reference: EntryReference {
        EntryReference(tier: tier, location: location, yiddish: yiddish, english: english, sense: sense)
    }
}

/// The origin of a candidate word, as listed in the design doc.
public enum Origin: String, Hashable, Sendable, CaseIterable {
    case germanic, hebrew, aramaic, slavic, loanword
}

/// One option in the candidates tier.
public struct CandidateEntry: Hashable, Sendable {
    public var location: SourceLocation
    public var yiddish: String
    public var english: String?
    public var sense: String?
    public var note: String
    public var origin: Origin
    public var register: String
    public var etymology: String
    /// Other Yiddish words considered for the same sense.
    public var alternatives: [String]

    public init(
        location: SourceLocation, yiddish: String, english: String?, sense: String?, note: String,
        origin: Origin, register: String, etymology: String, alternatives: [String]
    ) {
        self.location = location
        self.yiddish = yiddish
        self.english = english
        self.sense = sense
        self.note = note
        self.origin = origin
        self.register = register
        self.etymology = etymology
        self.alternatives = alternatives
    }
}

/// A suggested entry that conflicts with a canonical entry (W02.7). The suggested entry is
/// dropped from ``Lexicon/entries``; nothing is dropped without one of these.
public struct TierConflict: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        /// Same sense key, different `yiddish`. Canonical wins.
        case sameSense
        /// Same sense key, same `yiddish`: the suggested entry is redundant.
        case duplicate
        /// A spelling one entry treats as official the other lists as a variant, or both list
        /// the same variant (for different official spellings).
        case spellingClash
    }

    public var kind: Kind
    public var canonical: EntryReference
    public var suggested: EntryReference

    public init(kind: Kind, canonical: EntryReference, suggested: EntryReference) {
        self.kind = kind
        self.canonical = canonical
        self.suggested = suggested
    }
}

/// The loaded lexicon: canonical entries, the suggested entries that survived tier precedence,
/// the candidates, and the conflict report.
public struct Lexicon: Sendable {
    /// Canonical entries in file order, then surviving suggested entries in file order.
    public let entries: [LexiconEntry]
    /// Candidates in file order (never used for lookups).
    public let candidates: [CandidateEntry]
    /// Every conflict found between canonical and suggested, ordered by the suggested entry's
    /// position in its file, then by the canonical entry's position in its file.
    public let conflicts: [TierConflict]

    /// Loads and validates three YAML texts. Each must declare the matching `tier`.
    /// `candidates` nil means an empty candidates tier.
    ///
    /// Throws the first validation error (docs/lexicon-format.md, "Validation rules"); a
    /// canonical/suggested conflict is not an error but a ``TierConflict`` in ``conflicts``.
    public static func load(
        canonical: SourceText, suggested: SourceText, candidates: SourceText? = nil
    ) throws(GikhError) -> Lexicon {
        let canonicalEntries = try LexiconRules.loadEntries(canonical, tier: .canonical)
        let suggestedEntries = try LexiconRules.loadEntries(suggested, tier: .suggested)
        let candidateEntries = try candidates.map { (text) throws(GikhError) in
            try LexiconRules.loadCandidates(text)
        } ?? []
        let merged = LexiconRules.merge(canonical: canonicalEntries, suggested: suggestedEntries)
        return Lexicon(entries: merged.entries, candidates: candidateEntries, conflicts: merged.conflicts)
    }

    /// Reads `canonical.yaml`, `suggested.yaml` and `candidates.yaml` from `directory` (all
    /// three must exist; ``GikhError/fileUnreadable(path:)`` otherwise) and calls
    /// ``load(canonical:suggested:candidates:)`` with each file's path as its label.
    public static func load(directory: URL) throws(GikhError) -> Lexicon {
        func read(_ name: String) throws(GikhError) -> SourceText {
            let path = directory.appendingPathComponent(name).path
            guard let data = FileManager.default.contents(atPath: path),
                let text = String(data: data, encoding: .utf8)
            else { throw .fileUnreadable(path: path) }
            return SourceText(text: text, file: path)
        }
        let canonical = try read("canonical.yaml")
        let suggested = try read("suggested.yaml")
        let candidates = try read("candidates.yaml")
        return try load(canonical: canonical, suggested: suggested, candidates: candidates)
    }

    /// Entries of ``entries`` whose `english` equals `english` exactly (case-sensitive), in
    /// ``entries`` order.
    public func entries(english: String) -> [LexiconEntry] {
        entries.filter { $0.english == english }
    }

    /// Entries of ``entries`` whose `yiddish` has exactly the scalars of `yiddish` (no
    /// canonical equivalence: callers normalize first), in ``entries`` order.
    public func entries(yiddish: String) -> [LexiconEntry] {
        entries.filter { HebrewText.sameScalars($0.yiddish, yiddish) }
    }

    /// The official spelling recorded for `variant` by an entry in ``entries``, or nil.
    /// Variants compare by exact scalars (callers normalize first).
    public func officialSpelling(ofVariant variant: String) -> String? {
        entries.first { $0.variants.contains { HebrewText.sameScalars($0, variant) } }?.yiddish
    }

    /// True if `word` is the `yiddish` of some entry in ``entries`` (canonical or surviving
    /// suggested). Variants and candidates do not count. Compares exact scalars, not
    /// canonical equivalence: callers normalize first (``Orthography/normalize(_:)``).
    public func containsWord(_ word: String) -> Bool {
        entries.contains { HebrewText.sameScalars($0.yiddish, word) }
    }

    /// Dictionary 1 as data: one ``DictionaryEntry`` per entry with `keyword: true`, in
    /// ``entries`` order, with `dictionary: .keywords`, `namespace: .keywords`,
    /// `english: Signature(baseName: english, argumentLabels: nil)`,
    /// `yiddish: Signature(baseName: yiddish, argumentLabels: nil)` and the entry's location.
    /// W03 generates the compiled keyword table from this.
    public var keywordEntries: [DictionaryEntry] {
        entries.compactMap { entry in
            guard entry.keyword, let english = entry.english else { return nil }
            return DictionaryEntry(
                dictionary: .keywords, namespace: .keywords,
                english: Signature(baseName: english, argumentLabels: nil),
                yiddish: Signature(baseName: entry.yiddish, argumentLabels: nil), location: entry.location)
        }
    }
}
