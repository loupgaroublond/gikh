// W05 skeleton: the one-line messages `gikh fmt` and `gikh verify` print for lexer errors.
// Specification: docs/fmt-and-verify.md §6.3.

extension ModeBError {
    /// The message for this error, without position: `bidi marker LRI inside a token`,
    /// `invisible character U+FEFF in code`, `unterminated string literal`, … (§6.3, exactly).
    public var message: String {
        fatalError("unimplemented: W05")
    }

    /// The position the case carries (its `position` or `start`).
    public var position: TextPosition {
        fatalError("unimplemented: W05")
    }
}
