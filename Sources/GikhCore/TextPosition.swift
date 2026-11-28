// W03 skeleton: positions in a text (a `.gikh` file, or the parse text the Mode B lexer writes).
// Specification: docs/mode-b-lexer.md ("Positions").

/// A position in a text, given in every unit later waypoints need.
///
/// - `offset`: 0-based index in Unicode scalars from the start of the text (the unit W02 uses for
///   ``GikhError/formatCharacterInName(name:scalarOffset:scalar:)``). Invisible bidi markers count.
/// - `utf8Offset`: 0-based index in UTF-8 bytes from the start of the text (the unit swift-syntax
///   and the compiler use).
/// - `line`: 1-based. A line ends after `\n`, after `\r\n` (one line end, two scalars), or after a
///   `\r` not followed by `\n`. No other scalar ends a line.
/// - `column`: 1-based, counted in Unicode scalars from the start of the line. Markers and Hebrew
///   points each count as one scalar.
///
/// The position just past the last scalar of the text is valid (it is the `end` of a range that
/// reaches the end of the text).
public struct TextPosition: Hashable, Sendable, CustomStringConvertible {
    public var offset: Int
    public var utf8Offset: Int
    public var line: Int
    public var column: Int

    public init(offset: Int, utf8Offset: Int, line: Int, column: Int) {
        self.offset = offset
        self.utf8Offset = utf8Offset
        self.line = line
        self.column = column
    }

    /// `"<line>:<column>"`. Not asserted by tests.
    public var description: String { "\(line):\(column)" }
}

/// A half-open range `start ..< end` in a text. An empty range has `start == end`.
public struct TextRange: Hashable, Sendable, CustomStringConvertible {
    public var start: TextPosition
    public var end: TextPosition

    public init(start: TextPosition, end: TextPosition) {
        self.start = start
        self.end = end
    }

    public var description: String { "\(start)-\(end)" }
}
