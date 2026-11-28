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

    /// Uses the variants of ``Lexicon/entries`` (canonical and surviving suggested only).
    public init(lexicon: Lexicon) {
        fatalError("unimplemented: W02")
    }

    /// Splits `text` into words exactly as ``Orthography/applyingFinalForms(_:)`` does. Each
    /// word that equals (Swift `String` equality) a recorded variant is replaced by the bytes
    /// of its official spelling. Every other scalar — other words, unknown words, maqaf, ״,
    /// `_`, digits, Latin, anything else — is copied unchanged. Only whole words match, never
    /// part of a word. Callers normalize first (``Orthography/normalize(_:)``).
    ///
    /// Returns the new text and one ``VariantRewrite`` per replaced word, in input order.
    public func rewrite(_ text: String) -> (text: String, rewrites: [VariantRewrite]) {
        fatalError("unimplemented: W02")
    }
}
