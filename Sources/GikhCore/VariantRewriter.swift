// W02 skeleton: rewriting recorded spelling variants to the official spelling (W02.5).

/// One rewrite made by ``VariantRewriter``.
public struct VariantRewrite: Hashable, Sendable {
    /// The word as it appeared in the input.
    public var variant: String
    /// The official spelling it was replaced with.
    public var official: String
    /// 0-based index, in Unicode scalars of the input, where the variant started.
    public var scalarOffset: Int

    public init(variant: String, official: String, scalarOffset: Int) {
        self.variant = variant
        self.official = official
        self.scalarOffset = scalarOffset
    }
}

/// Rewrites known spelling variants to their official spelling, whole word by whole word.
public struct VariantRewriter: Sendable {

    /// Recorded variant → official spelling. Keys compare with Swift `String` equality.
    private let officialByVariant: [String: String]

    /// Uses the variants of ``Lexicon/entries`` (canonical and surviving suggested only).
    public init(lexicon: Lexicon) {
        var officialByVariant: [String: String] = [:]
        for entry in lexicon.entries {
            for variant in entry.variants where officialByVariant[variant] == nil {
                officialByVariant[variant] = entry.yiddish
            }
        }
        self.officialByVariant = officialByVariant
    }

    /// Splits `text` into words exactly as ``Orthography/applyingFinalForms(_:)`` does. Each
    /// word that equals (Swift `String` equality) a recorded variant is replaced by the bytes
    /// of its official spelling. Every other scalar — other words, unknown words, maqaf, ״,
    /// `_`, digits, Latin, anything else — is copied unchanged. Only whole words match, never
    /// part of a word. Callers normalize first (``Orthography/normalize(_:)``).
    ///
    /// Returns the new text and one ``VariantRewrite`` per replaced word, in input order.
    public func rewrite(_ text: String) -> (text: String, rewrites: [VariantRewrite]) {
        let scalars = Array(text.unicodeScalars)
        var output = String.UnicodeScalarView()
        var rewrites: [VariantRewrite] = []
        var copied = 0
        for range in HebrewText.wordRanges(scalars) {
            let word = HebrewText.string(scalars[range])
            guard let official = officialByVariant[word] else { continue }
            output.append(contentsOf: scalars[copied..<range.lowerBound])
            output.append(contentsOf: official.unicodeScalars)
            copied = range.upperBound
            rewrites.append(VariantRewrite(variant: word, official: official, scalarOffset: range.lowerBound))
        }
        output.append(contentsOf: scalars[copied...])
        return (String(output), rewrites)
    }
}
