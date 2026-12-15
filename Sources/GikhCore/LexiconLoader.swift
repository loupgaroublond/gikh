// Internal: the tier-file loader and validation rules of docs/lexicon-format.md sections 3, 4
// and 6.

enum LexiconRules {

    // MARK: Values

    /// Rules Y1–Y4 (or Y1, Y2, Y3v for a variant) of docs/lexicon-format.md 6.2.
    ///
    /// A word that is not a variant may be a compound (D-0144 item 2): two or more words joined by
    /// one maqaf each, every one of them a word by these rules. `nonFinal` is the entry's
    /// `non-final: true` (D-0144 item 1): the last letter must then be a bare כ מ נ פ צ, and every
    /// other letter follows the final-form rule as before.
    static func yiddishWordProblem(_ word: String, isVariant: Bool, nonFinal: Bool = false) -> ValueProblem? {
        // Y1
        if HebrewText.isBlank(word) { return .empty }
        // Y2
        let stored = Orthography.normalize(word)
        if !HebrewText.sameScalars(stored, word) { return .notStoredForm(storedForm: stored) }
        // Y3 / Y3v
        let scalars = Array(word.unicodeScalars)
        for (i, s) in scalars.enumerated() {
            let allowed: Bool
            if HebrewText.isLetter(s) {
                allowed = true
            } else if HebrewText.isMark(s) {
                if isVariant {
                    allowed = i > 0 && (HebrewText.isLetter(scalars[i - 1]) || HebrewText.isMark(scalars[i - 1]))
                } else {
                    allowed = i > 0 && HebrewText.isLetter(scalars[i - 1])
                        && Orthography.allowedPointedLetters.contains([scalars[i - 1].value, s.value])
                }
            } else if HebrewText.isGershayim(s) {
                allowed = HebrewText.isWordScalar(scalars, at: i)
            } else if HebrewText.isMaqaf(s), !isVariant {
                // Between two words of one entry: a letter or mark before it, a letter after it.
                allowed = i > 0 && i + 1 < scalars.count
                    && (HebrewText.isLetter(scalars[i - 1]) || HebrewText.isMark(scalars[i - 1]))
                    && HebrewText.isLetter(scalars[i + 1])
            } else {
                allowed = false
            }
            if !allowed { return .disallowedCharacter(scalarOffset: i, scalar: s) }
        }
        // Y4
        if !isVariant {
            var expected = Array(Orthography.applyingFinalForms(word).unicodeScalars)
            if nonFinal {
                // The mark speaks of the last letter only: the word as the rule writes it, with the
                // last letter back in its non-final form. (A marked word whose last letter has no
                // final form is refused by the loader, under the key `non-final`.)
                if let last = expected.last, let bare = Orthography.finalToNonFinal[last.value] {
                    expected[expected.count - 1] = Unicode.Scalar(bare)!
                }
            }
            if !HebrewText.sameScalars(HebrewText.string(expected), word) {
                return .wrongFinalForms(expected: HebrewText.string(expected))
            }
        }
        return nil
    }

    /// The casing class of a valid `english` value, or nil if the value is not a valid word.
    static func casing(ofEnglish english: String) -> EnglishCasing? {
        let scalars = english.unicodeScalars
        if !scalars.isEmpty, scalars.allSatisfy(HebrewText.isASCIILower) { return .word }
        if scalars.count >= 2, scalars.allSatisfy(HebrewText.isASCIIUpper) { return .acronym }
        return nil
    }

    // MARK: Sense keys and spelling clashes

    /// docs/lexicon-format.md 3.4.
    static func sameSenseKey(
        _ a: (english: String?, sense: String?), _ b: (english: String?, sense: String?)
    ) -> Bool {
        switch (a.english, b.english) {
        case let (x?, y?):
            return x == y && (a.sense == nil || b.sense == nil || a.sense == b.sense)
        case (nil, nil):
            return a.sense != nil && a.sense == b.sense
        default:
            return false
        }
    }

    /// The spellings of `second` (its `yiddish`, then its variants) that clash with `first`,
    /// in that order: `second`'s yiddish listed among `first`'s variants, a variant of `second`
    /// that is `first`'s yiddish, or a variant both list. Empty when the two have the same
    /// `yiddish`.
    static func clashingSpellings(first: LexiconEntry, second: LexiconEntry) -> [String] {
        guard first.yiddish != second.yiddish else { return [] }
        var result: [String] = []
        if first.variants.contains(second.yiddish) { result.append(second.yiddish) }
        for variant in second.variants where variant == first.yiddish || first.variants.contains(variant) {
            result.append(variant)
        }
        return result
    }

    // MARK: Tier files

    static let lexiconKeys: Set<String> = ["yiddish", "english", "sense", "note", "keyword", "variants", "non-final"]
    static let candidateKeys: Set<String> = [
        "yiddish", "english", "sense", "note", "origin", "register", "etymology", "alternatives",
    ]

    /// The fields every tier shares, validated in the order of docs/lexicon-format.md 6.3.
    private struct CommonFields {
        var yiddish: String
        var english: String?
        var sense: String?
        var note: String
    }

    private static func requireCommon(_ entry: YAMLEntry, extraRequired: [String]) throws(GikhError) {
        if !entry.has("yiddish") { throw .missingKey(entry.location, key: "yiddish") }
        if !entry.has("english") && !entry.has("sense") { throw .missingKey(entry.location, key: "english") }
        if !entry.has("note") { throw .missingKey(entry.location, key: "note") }
        for key in extraRequired where !entry.has(key) { throw .missingKey(entry.location, key: key) }
    }

    private static func readCommon(_ entry: YAMLEntry, nonFinal: Bool = false) throws(GikhError) -> CommonFields {
        let location = entry.location
        let yiddish = try entry.string("yiddish") ?? ""
        if let problem = yiddishWordProblem(yiddish, isVariant: false, nonFinal: nonFinal) {
            throw .invalidValue(location, key: "yiddish", problem: problem)
        }
        // A mark on a word whose last letter is no bare כ מ נ פ צ says nothing: refused, so that a
        // mark never stays behind on a respelled word.
        if nonFinal, yiddish.unicodeScalars.last.map({ Orthography.nonFinalToFinal[$0.value] == nil }) ?? true {
            throw .invalidValue(location, key: "non-final", problem: .wrongFinalForms(expected: yiddish))
        }
        let english = try entry.string("english")
        if let english, casing(ofEnglish: english) == nil {
            throw .invalidValue(location, key: "english", problem: .invalidEnglishWord)
        }
        // W02.13: an internal ״ belongs to acronyms written in capitals, never to a lower-case word.
        if let english, casing(ofEnglish: english) == .word,
            let offset = yiddish.unicodeScalars.firstIndex(where: HebrewText.isGershayim)
        {
            throw .invalidValue(
                location, key: "yiddish",
                problem: .disallowedCharacter(
                    scalarOffset: yiddish.unicodeScalars.distance(from: yiddish.unicodeScalars.startIndex, to: offset),
                    scalar: Orthography.gershayim))
        }
        let sense = try entry.string("sense")
        if let sense, HebrewText.isBlank(sense) { throw .invalidValue(location, key: "sense", problem: .empty) }
        let note = try entry.string("note") ?? ""
        if HebrewText.isBlank(note) { throw .invalidValue(location, key: "note", problem: .empty) }
        return CommonFields(yiddish: yiddish, english: english, sense: sense, note: note)
    }

    /// Loads a canonical or suggested tier file.
    static func loadEntries(_ source: SourceText, tier: Tier) throws(GikhError) -> [LexiconEntry] {
        let yaml = try YAMLFile(source)
        let items = try YAMLTopLevel.read(
            yaml, knownKeys: ["format", "tier", "entries"], tier: tier, listKey: "entries")
        var entries: [LexiconEntry] = []
        for item in items {
            try item.checkKeys(lexiconKeys)
            try requireCommon(item, extraRequired: [])
            // `non-final: true` (D-0144 item 1, D-0156 item 2): the last letter is non-final on purpose.
            var nonFinal = false
            if let node = item.value("non-final") {
                switch node.scalarText {
                case "true": nonFinal = true
                case "false": nonFinal = false
                default: throw .wrongType(item.location, key: "non-final", expected: .boolean)
                }
            }
            let common = try readCommon(item, nonFinal: nonFinal)
            var keyword = false
            if let node = item.value("keyword") {
                switch node.scalarText {
                case "true": keyword = true
                case "false": keyword = false
                default: throw .wrongType(item.location, key: "keyword", expected: .boolean)
                }
            }
            if keyword, common.english.flatMap(casing(ofEnglish:)) != .word {
                throw .invalidValue(item.location, key: "keyword", problem: .keywordNeedsLowerCaseEnglish)
            }
            let variants = try item.strings("variants") ?? []
            for (index, variant) in variants.enumerated() {
                if let problem = yiddishWordProblem(variant, isVariant: true) {
                    throw .invalidValue(item.location, key: "variants", problem: problem)
                }
                if variant == common.yiddish {
                    throw .invalidValue(item.location, key: "variants", problem: .variantIsOfficialSpelling)
                }
                if variants[..<index].contains(variant) {
                    throw .invalidValue(item.location, key: "variants", problem: .duplicateVariant)
                }
            }
            entries.append(
                LexiconEntry(
                    tier: tier, location: item.location, yiddish: common.yiddish, english: common.english,
                    sense: common.sense, note: common.note, keyword: keyword, variants: variants, nonFinal: nonFinal))
        }
        try checkAcrossEntries(entries)
        return entries
    }

    /// docs/lexicon-format.md 6.4.
    private static func checkAcrossEntries(_ entries: [LexiconEntry]) throws(GikhError) {
        for (i, second) in entries.enumerated() {
            for first in entries[..<i] {
                if sameSenseKey((first.english, first.sense), (second.english, second.sense)) {
                    throw .duplicateSense(first: first.reference, second: second.reference)
                }
                if let variant = clashingSpellings(first: first, second: second).first {
                    throw .variantConflict(variant: variant, first: first.reference, second: second.reference)
                }
            }
        }
    }

    /// Loads a candidates tier file.
    static func loadCandidates(_ source: SourceText) throws(GikhError) -> [CandidateEntry] {
        let yaml = try YAMLFile(source)
        let items = try YAMLTopLevel.read(
            yaml, knownKeys: ["format", "tier", "entries"], tier: .candidates, listKey: "entries")
        var candidates: [CandidateEntry] = []
        for item in items {
            let location = item.location
            try item.checkKeys(candidateKeys)
            try requireCommon(item, extraRequired: ["origin", "register", "etymology"])
            let common = try readCommon(item)
            let originText = try item.string("origin") ?? ""
            guard let origin = Origin(rawValue: originText) else {
                throw .invalidValue(location, key: "origin", problem: .unknownOrigin(originText))
            }
            let register = try item.string("register") ?? ""
            if HebrewText.isBlank(register) { throw .invalidValue(location, key: "register", problem: .empty) }
            let etymology = try item.string("etymology") ?? ""
            if HebrewText.isBlank(etymology) { throw .invalidValue(location, key: "etymology", problem: .empty) }
            let alternatives = try item.strings("alternatives") ?? []
            for alternative in alternatives {
                if let problem = yiddishWordProblem(alternative, isVariant: false) {
                    throw .invalidValue(location, key: "alternatives", problem: problem)
                }
            }
            candidates.append(
                CandidateEntry(
                    location: location, yiddish: common.yiddish, english: common.english, sense: common.sense,
                    note: common.note, origin: origin, register: register, etymology: etymology,
                    alternatives: alternatives))
        }
        return candidates
    }

    // MARK: Tier precedence (docs/lexicon-format.md 4)

    static func merge(canonical: [LexiconEntry], suggested: [LexiconEntry]) -> (
        entries: [LexiconEntry], conflicts: [TierConflict]
    ) {
        var conflicts: [TierConflict] = []
        var survivors: [LexiconEntry] = []
        for s in suggested {
            var dropped = false
            for c in canonical {
                let kind: TierConflict.Kind
                if sameSenseKey((s.english, s.sense), (c.english, c.sense)) {
                    kind = s.yiddish == c.yiddish ? .duplicate : .sameSense
                } else if !clashingSpellings(first: c, second: s).isEmpty {
                    kind = .spellingClash
                } else {
                    continue
                }
                conflicts.append(TierConflict(kind: kind, canonical: c.reference, suggested: s.reference))
                dropped = true
            }
            if !dropped { survivors.append(s) }
        }
        return (canonical + survivors, conflicts)
    }
}
