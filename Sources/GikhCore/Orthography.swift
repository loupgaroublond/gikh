// W02 skeleton: character-level rules from the design doc's "Orthography" section.
// Specification: docs/lexicon-format.md ("Orthography"). Test plan: docs/w02-test-plan.md.
//
// IMPORTANT for tests and implementation: Swift's `String ==` uses canonical equivalence, so
// "\u{FB2E}" == "\u{05D0}\u{05B7}" is true. Every assertion about stored form compares
// `Array(s.unicodeScalars)` (or `Array(s.utf8)`), never `String ==`.

public enum Orthography {

    /// Maqaf ־ (U+05BE): joins the words of one name where English has a camelCase hump.
    public static let maqaf: Unicode.Scalar = "\u{05BE}"

    /// Gershayim ״ (U+05F4): leading capital marker, or inside an acronym.
    public static let gershayim: Unicode.Scalar = "\u{05F4}"

    /// Returns `text` in the stored form (W02.1).
    ///
    /// Exactly two changes are made; every other scalar is copied unchanged, in order:
    ///
    /// 1. **Hebrew presentation forms are decomposed.** Every scalar in U+FB1D–U+FB4E that has a
    ///    *canonical* decomposition in Unicode is replaced by its full canonical decomposition
    ///    (for example U+FB2E → U+05D0 U+05B7; U+FB2C → U+05E9 U+05BC U+05C1). The scalars in that
    ///    range with only a compatibility decomposition (U+FB20–U+FB29, U+FB4F) and U+FB1E are not
    ///    changed. The full table is in docs/lexicon-format.md.
    /// 2. **Marks on a Hebrew letter are put in canonical order.** A *mark run* is the maximal
    ///    sequence of scalars with a non-zero canonical combining class that immediately follows a
    ///    Hebrew letter (U+05D0–U+05EA or U+05F0–U+05F2, including one produced by step 1). Each
    ///    run is stably sorted by canonical combining class (Unicode's canonical ordering).
    ///
    /// Nothing else changes: ligatures װ ױ ײ (U+05F0–U+05F2) are never split, two letters are
    /// never joined into a ligature, final/non-final forms are not touched, ״ and `"` are never
    /// swapped, and scalars outside Hebrew (Latin letters with marks included) keep their bytes.
    /// Choosing between a ligature and two letters is a spelling question handled by
    /// ``VariantRewriter`` from the lexicon, not by normalization.
    ///
    /// Idempotent: `normalize(normalize(x))` has the same scalars as `normalize(x)`.
    public static func normalize(_ text: String) -> String {
        // Step 1: decompose the Hebrew presentation forms.
        var scalars: [Unicode.Scalar] = []
        scalars.reserveCapacity(text.unicodeScalars.count)
        for s in text.unicodeScalars {
            if let decomposition = presentationDecompositions[s.value] {
                scalars.append(contentsOf: decomposition.map { Unicode.Scalar($0)! })
            } else {
                scalars.append(s)
            }
        }
        // Step 2: stably sort each mark run that follows a Hebrew letter.
        var i = 0
        while i < scalars.count {
            guard HebrewText.isLetter(scalars[i]) else {
                i += 1
                continue
            }
            let start = i + 1
            var end = start
            while end < scalars.count, combiningClass(scalars[end]) != 0 { end += 1 }
            if end - start > 1 {
                let run = scalars[start..<end].enumerated().sorted {
                    let a = combiningClass($0.element), b = combiningClass($1.element)
                    return a != b ? a < b : $0.offset < $1.offset
                }
                scalars.replaceSubrange(start..<end, with: run.map(\.element))
            }
            i = max(end, i + 1)
        }
        return HebrewText.string(scalars)
    }

    private static func combiningClass(_ s: Unicode.Scalar) -> UInt8 {
        s.properties.canonicalCombiningClass.rawValue
    }

    /// The canonical decompositions of U+FB1D–U+FB4E (docs/lexicon-format.md 2.2).
    private static let presentationDecompositions: [UInt32: [UInt32]] = [
        0xFB1D: [0x05D9, 0x05B4], 0xFB1F: [0x05F2, 0x05B7],
        0xFB2A: [0x05E9, 0x05C1], 0xFB2B: [0x05E9, 0x05C2],
        0xFB2C: [0x05E9, 0x05BC, 0x05C1], 0xFB2D: [0x05E9, 0x05BC, 0x05C2],
        0xFB2E: [0x05D0, 0x05B7], 0xFB2F: [0x05D0, 0x05B8],
        0xFB30: [0x05D0, 0x05BC], 0xFB31: [0x05D1, 0x05BC],
        0xFB32: [0x05D2, 0x05BC], 0xFB33: [0x05D3, 0x05BC],
        0xFB34: [0x05D4, 0x05BC], 0xFB35: [0x05D5, 0x05BC],
        0xFB36: [0x05D6, 0x05BC], 0xFB38: [0x05D8, 0x05BC],
        0xFB39: [0x05D9, 0x05BC], 0xFB3A: [0x05DA, 0x05BC],
        0xFB3B: [0x05DB, 0x05BC], 0xFB3C: [0x05DC, 0x05BC],
        0xFB3E: [0x05DE, 0x05BC], 0xFB40: [0x05E0, 0x05BC],
        0xFB41: [0x05E1, 0x05BC], 0xFB43: [0x05E3, 0x05BC],
        0xFB44: [0x05E4, 0x05BC], 0xFB46: [0x05E6, 0x05BC],
        0xFB47: [0x05E7, 0x05BC], 0xFB48: [0x05E8, 0x05BC],
        0xFB49: [0x05E9, 0x05BC], 0xFB4A: [0x05EA, 0x05BC],
        0xFB4B: [0x05D5, 0x05B9], 0xFB4C: [0x05D1, 0x05BF],
        0xFB4D: [0x05DB, 0x05BF], 0xFB4E: [0x05E4, 0x05BF],
    ]

    /// True for the format characters forbidden inside names: U+200B–U+200F, U+202A–U+202E and
    /// U+2060–U+206F. (The design doc lists U+200B–U+200D; U+200E LRM and U+200F RLM are added
    /// because Gikh's bidi markers must never be inside a name.)
    public static func isForbiddenFormatCharacter(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x200B...0x200F, 0x202A...0x202E, 0x2060...0x206F: return true
        default: return false
        }
    }

    /// True for every scalar forbidden inside a name (W02.2, W02.11): the scalars of
    /// ``isForbiddenFormatCharacter(_:)`` and every Unicode default-ignorable code point or bidi
    /// control (U+061C, U+00AD, U+FEFF, U+180E, variation selectors, tags, Hangul fillers, …).
    /// Swift would read a name containing one as a different name than the reader sees.
    public static func isForbiddenInName(_ scalar: Unicode.Scalar) -> Bool {
        isForbiddenFormatCharacter(scalar) || scalar.properties.isDefaultIgnorableCodePoint
            || scalar.properties.isBidiControl
    }

    /// Checks the format-character rule for one name (W02.2, W02.11) and nothing else.
    ///
    /// Throws ``GikhError/formatCharacterInName(name:scalarOffset:scalar:)`` for the first
    /// scalar for which ``isForbiddenInName(_:)`` is true, where `scalarOffset` is its 0-based index in `name.unicodeScalars`.
    /// Returns normally for any name without one (including the empty string). Does not
    /// normalize first: offsets refer to `name` as given.
    public static func validateName(_ name: String) throws(GikhError) {
        for (offset, scalar) in name.unicodeScalars.enumerated() where isForbiddenInName(scalar) {
            throw .formatCharacterInName(name: name, scalarOffset: offset, scalar: scalar)
        }
    }

    /// Returns `text` with final and non-final letter forms fixed, word by word (W02.3).
    ///
    /// A *word* is a maximal run of Hebrew letters (U+05D0–U+05EA, U+05F0–U+05F2), Hebrew marks
    /// (scalars in U+0591–U+05C7 with a non-zero canonical combining class), and any ״ that has
    /// a Hebrew letter or mark immediately before it and a Hebrew letter immediately after it
    /// (an acronym's internal gershayim, which does not end a word). Everything else ends a word: maqaf,
    /// underscore, digits, Latin letters, a leading ״, any other scalar, and the ends of `text`.
    ///
    /// In each word:
    /// - a final letter (ך ם ן ף ץ) that is not the word's last letter becomes its non-final
    ///   form (כ מ נ פ צ); any marks after it are kept;
    /// - the word's last letter, if it is one of כ מ נ פ צ **with no mark after it**, becomes
    ///   its final form. A last letter that carries a mark (פּ, פֿ, כּ, כֿ) is left unchanged:
    ///   this function never adds or removes a mark.
    ///
    /// Every other scalar is copied unchanged. Idempotent.
    public static func applyingFinalForms(_ text: String) -> String {
        var scalars = Array(text.unicodeScalars)
        for word in HebrewText.wordRanges(scalars) {
            let letters = word.filter { HebrewText.isLetter(scalars[$0]) }
            guard let last = letters.last else { continue }
            for index in letters where index != last {
                if let nonFinal = finalToNonFinal[scalars[index].value] {
                    scalars[index] = Unicode.Scalar(nonFinal)!
                }
            }
            let hasMarkAfter = last + 1 < word.upperBound && HebrewText.isMark(scalars[last + 1])
            if !hasMarkAfter, let final = nonFinalToFinal[scalars[last].value] {
                scalars[last] = Unicode.Scalar(final)!
            }
        }
        return HebrewText.string(scalars)
    }

    /// ך ם ן ף ץ → כ מ נ פ צ.
    static let finalToNonFinal: [UInt32: UInt32] = [
        0x05DA: 0x05DB, 0x05DD: 0x05DE, 0x05DF: 0x05E0, 0x05E3: 0x05E4, 0x05E5: 0x05E6,
    ]
    /// כ מ נ פ צ → ך ם ן ף ץ.
    static let nonFinalToFinal: [UInt32: UInt32] = [
        0x05DB: 0x05DA, 0x05DE: 0x05DD, 0x05E0: 0x05DF, 0x05E4: 0x05E3, 0x05E6: 0x05E5,
    ]

    /// The sixteen allowed pointed letters as (base, mark) pairs (docs/lexicon-format.md 2.1).
    static let allowedPointedLetters: Set<[UInt32]> = [
        [0x05D0, 0x05B7], [0x05D0, 0x05B8], [0x05E4, 0x05BC], [0x05E4, 0x05BF], [0x05F2, 0x05B7],
        [0x05DB, 0x05BC], [0x05E9, 0x05C2], [0x05EA, 0x05BC], [0x05D5, 0x05BC], [0x05D9, 0x05B4],
        [0x05D1, 0x05BC], [0x05D1, 0x05BF], [0x05D3, 0x05BC], [0x05D2, 0x05BC], [0x05EA, 0x05BF],
        [0x05DB, 0x05BF],
    ]
}
