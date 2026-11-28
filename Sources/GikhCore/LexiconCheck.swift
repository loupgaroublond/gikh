// W02 skeleton: the lexicon check (W02.8). Every Yiddish word used by dictionaries 1, 2, 3
// and 5 must be a canonical or suggested word.

/// A Yiddish word used by a dictionary but missing from the lexicon.
public struct MissingWord: Hashable, Sendable {
    public var word: String
    /// Every entry that uses the word, in input order, each listed once.
    public var usedBy: [DictionaryEntry]

    public init(word: String, usedBy: [DictionaryEntry]) {
        self.word = word
        self.usedBy = usedBy
    }
}

public enum LexiconCheck {

    /// The Yiddish words of one signature, in order, duplicates kept: the words of its
    /// `baseName` followed by the words of each argument label. Words are found as in
    /// ``Orthography/applyingFinalForms(_:)`` (Hebrew-letter runs, an acronym's internal ״
    /// kept inside the word). The label `_`, digits, Latin letters, maqaf, a leading ״ and
    /// `_` are not words.
    public static func yiddishWords(of signature: Signature) -> [String] {
        ([signature.baseName] + (signature.argumentLabels ?? [])).flatMap { name in
            let scalars = Array(name.unicodeScalars)
            return HebrewText.wordRanges(scalars).map { HebrewText.string(scalars[$0]) }
        }
    }

    /// Lists every word from ``yiddishWords(of:)`` of every entry's `yiddish` signature for
    /// which ``Lexicon/containsWord(_:)`` is false. Each missing word appears once, in order
    /// of first use (entry order, then position in the signature). An empty result means the
    /// check passes. Callers pass the entries of dictionaries 1, 2, 3 and 5 in that order.
    public static func missingWords(in entries: [DictionaryEntry], lexicon: Lexicon) -> [MissingWord] {
        // Keys are scalar arrays, so the check agrees with `containsWord` (exact scalars).
        let known = Set(lexicon.entries.map { Array($0.yiddish.unicodeScalars) })
        var missing: [MissingWord] = []
        var indexOfWord: [[Unicode.Scalar]: Int] = [:]
        for entry in entries {
            var listed: Set<Int> = []
            for word in yiddishWords(of: entry.yiddish) where !known.contains(Array(word.unicodeScalars)) {
                if let index = indexOfWord[Array(word.unicodeScalars)] {
                    if listed.insert(index).inserted { missing[index].usedBy.append(entry) }
                } else {
                    indexOfWord[Array(word.unicodeScalars)] = missing.count
                    listed.insert(missing.count)
                    missing.append(MissingWord(word: word, usedBy: [entry]))
                }
            }
        }
        return missing
    }
}
