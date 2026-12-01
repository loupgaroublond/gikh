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

// MARK: Task 0102 (D-0054): entries that respelling would merge

/// Two lexicon entries whose words differ as written but are the same word once respelled
/// (`Orthography.normalize`, then every recorded variant in official spelling): A→B would write
/// both names alike, and B→A could not tell them apart (D-0054).
public struct RespellingMerge: Hashable, Sendable {
    /// The word both entries end as, in official spelling.
    public var official: String
    /// The earlier entry, in ``Lexicon/entries`` order.
    public var first: EntryReference
    /// The later entry.
    public var second: EntryReference

    public init(official: String, first: EntryReference, second: EntryReference) {
        self.official = official
        self.first = first
        self.second = second
    }

    /// `two entries are both written '<official>' after respelling: <second>; earlier: <first>`,
    /// each entry written `<file>:<line> [<tier>] <yiddish> = <english>`, followed by
    /// ` (sense: <sense>)` when it has one (as `gikh lexicon` writes an entry).
    public var message: String {
        "two entries are both written '\(official)' after respelling: \(Self.describe(second)); earlier: \(Self.describe(first))"
    }

    private static func describe(_ reference: EntryReference) -> String {
        var text = "\(reference.location) [\(reference.tier.rawValue)] \(reference.yiddish)"
        if let english = reference.english { text += " = \(english)" }
        if let sense = reference.sense { text += " (sense: \(sense))" }
        return text
    }
}

extension LexiconCheck {

    /// Every pair of entries of `lexicon.entries` whose words are equal after respelling with
    /// `spellings` but differ as written (exact scalars); each later entry paired with the first
    /// such earlier entry (D-0054, task 0102).
    ///
    /// "Respelled" is what `fmt` without the keyword exception makes of a word, the spelling A→B
    /// writes (`ModeBFormatter.spellWord` with no keyword words): normalized, then every recorded
    /// variant in official spelling. Entries with the same word as written (two senses, two English
    /// words) are never a merge; candidates are not checked.
    public static func respellingMerges(in lexicon: Lexicon, spellings: SpellingTable) -> [RespellingMerge] {
        // Earlier entries by their respelled word, in entries order.
        var earlier: [[Unicode.Scalar]: [LexiconEntry]] = [:]
        var merges: [RespellingMerge] = []
        for entry in lexicon.entries {
            let written = Array(entry.yiddish.unicodeScalars)
            let respelled = ModeBFormatter.spellWord(written, spellings: spellings).scalars
            if let first = earlier[respelled]?.first(where: { Array($0.yiddish.unicodeScalars) != written }) {
                merges.append(
                    RespellingMerge(official: HebrewText.string(respelled), first: first.reference, second: entry.reference))
            }
            earlier[respelled, default: []].append(entry)
        }
        return merges
    }
}

// MARK: Task 0106 (D-0074 item 1): a generated name with a Latin letter

extension LexiconCheck {

    /// Every entry whose `yiddish` signature contains a Latin letter, in input order, each entry
    /// once. The base name and every argument label are read; `_` and digits are not letters. The
    /// base name `subscript` of an entry whose English base name is also `subscript` is Swift's
    /// keyword and is not read (its labels are). A Latin letter is a scalar in U+0041–005A,
    /// U+0061–007A, U+00AA, U+00BA, U+00C0–024F except U+00D7 and U+00F7, U+0250–02AF,
    /// U+1D00–1DBF, U+1E00–1EFF, U+2C60–2C7F, U+A720–A7FF, U+AB30–AB6F, U+FB00–FB06,
    /// U+FF21–FF3A, U+FF41–FF5A.
    ///
    /// Separate from ``missingWords(in:lexicon:)``, which skips Latin letters by design: Mode B is
    /// 100% Yiddish, so a Latin letter in a generated name is refused wherever it came from
    /// (a lexicon word, the generator, a hand edit, dictionary 5).
    public static func namesWithLatinLetters(in entries: [DictionaryEntry]) -> [DictionaryEntry] {
        entries.filter { entry in
            var names = entry.yiddish.argumentLabels ?? []
            if !(entry.yiddish.baseName == "subscript" && entry.english.baseName == "subscript") {
                names.append(entry.yiddish.baseName)
            }
            return names.contains { $0.unicodeScalars.contains(where: isLatinLetter) }
        }
    }

    /// `entry` with every label the compiler itself names written as `_`: the label `wrappedValue`
    /// of an initializer entry whose English label at the same position is `wrappedValue` too. The
    /// generator keeps that label in English for a property wrapper (BG §7.1, D-0111 item 2), because
    /// the compiler calls `init(wrappedValue:…)` by that name; it is no generated Yiddish name, and
    /// `gikh bridge --lexicon-check` does not read it for Latin letters. Any other entry is returned
    /// as it is.
    public static func withoutCompilerNamedLabels(_ entry: DictionaryEntry) -> DictionaryEntry {
        guard entry.english.baseName == "init", let english = entry.english.argumentLabels,
            let yiddish = entry.yiddish.argumentLabels, english.count == yiddish.count
        else { return entry }
        var result = entry
        result.yiddish.argumentLabels = zip(english, yiddish).map { e, y in
            e == "wrappedValue" && y == "wrappedValue" ? "_" : y
        }
        return result
    }

    /// The Latin-letter ranges of ``namesWithLatinLetters(in:)``.
    static func isLatinLetter(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x41...0x5A, 0x61...0x7A, 0xAA, 0xBA: return true
        case 0xD7, 0xF7: return false
        case 0xC0...0x24F, 0x250...0x2AF, 0x1D00...0x1DBF, 0x1E00...0x1EFF, 0x2C60...0x2C7F,
            0xA720...0xA7FF, 0xAB30...0xAB6F, 0xFB00...0xFB06, 0xFF21...0xFF3A, 0xFF41...0xFF5A:
            return true
        default: return false
        }
    }
}
