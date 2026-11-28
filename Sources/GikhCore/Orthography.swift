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
        fatalError("unimplemented: W02")
    }

    /// True for the format characters forbidden inside names: U+200B–U+200F, U+202A–U+202E and
    /// U+2060–U+206F. (The design doc lists U+200B–U+200D; U+200E LRM and U+200F RLM are added
    /// because Gikh's bidi markers must never be inside a name.)
    public static func isForbiddenFormatCharacter(_ scalar: Unicode.Scalar) -> Bool {
        fatalError("unimplemented: W02")
    }

    /// Checks the format-character rule for one name (W02.2) and nothing else.
    ///
    /// Throws ``GikhError/formatCharacterInName(name:scalarOffset:scalar:)`` for the first
    /// forbidden scalar, where `scalarOffset` is its 0-based index in `name.unicodeScalars`.
    /// Returns normally for any name without one (including the empty string). Does not
    /// normalize first: offsets refer to `name` as given.
    public static func validateName(_ name: String) throws(GikhError) {
        fatalError("unimplemented: W02")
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
        fatalError("unimplemented: W02")
    }
}
