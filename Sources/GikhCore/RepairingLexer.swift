// W05 skeleton: lexing past bidi markers that sit inside a token (task 0043), so `gikh verify` can
// name every one of them. Built on the public `ModeBLexer.lex`; ModeBLexerCore is unchanged.
// Specification: docs/fmt-and-verify.md ("Reading unformatted or damaged input").

/// A bidi marker that was inside a token, and where it was in the input.
public struct RemovedMarker: Hashable, Sendable {
    public var marker: Unicode.Scalar
    public var position: TextPosition

    public init(marker: Unicode.Scalar, position: TextPosition) {
        self.marker = marker
        self.position = position
    }
}

/// The input with every marker that was inside a token removed, lexed.
public struct RepairedLexing: Sendable {
    /// `lexed.source` is the input without the removed markers.
    public let lexed: LexedModeB
    /// The removed markers, in input order, with their positions in the input.
    public let removed: [RemovedMarker]
    /// For each scalar offset of `lexed.source` (and its end), the offset in the input.
    let inputOffsets: [Int]
    /// The input's position of every scalar boundary.
    let inputPositions: [TextPosition]

    init(lexed: LexedModeB, removed: [RemovedMarker], inputOffsets: [Int], inputPositions: [TextPosition]) {
        self.lexed = lexed
        self.removed = removed
        self.inputOffsets = inputOffsets
        self.inputPositions = inputPositions
    }

    /// The input position of a position in `lexed.source`.
    public func inputPosition(of position: TextPosition) -> TextPosition {
        fatalError("unimplemented: W05")
    }
}

extension ModeBLexer {

    /// Like ``lex(_:)``, but a marker inside a token is removed and recorded instead of thrown:
    /// lex; on `markerInsideToken`, remove that one scalar, record it with its input position,
    /// and lex again. Any other error is thrown with its position mapped back to the input.
    public func lexRemovingMarkersInsideTokens(_ text: String) throws(ModeBError) -> RepairedLexing {
        fatalError("unimplemented: W05")
    }
}
