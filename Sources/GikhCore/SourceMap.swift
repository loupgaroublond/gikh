// W04 skeleton: the source map from Mode C tokens back to the `.gikh` file (design doc,
// "Diagnostics and the source map"). Specification: docs/b-to-c.md ("The source map").

/// What B→C did with a token.
public enum SourceMapEntryKind: String, Hashable, Sendable, CaseIterable {
    /// A Yiddish keyword written in English (`לאז` → `let`, `#אויב` → `#if`, and `״סארט` →
    /// `Type` after a `.`).
    case keyword
    /// A word copied as written (a name, or a word that is not a keyword table key).
    case name
    /// A name written in English because the fallback table says so (`גוף` → `body`).
    case fallback
    /// A module name written as the toolchain compiles it (`״פרוב` → `_פרוב`).
    case module
    /// Any other token: numbers, operators, punctuation, string parts, comments, regex literals.
    /// The text differs from the Mode B text only by the slash flip.
    case text
}

/// One Mode C token and where it came from.
public struct SourceMapEntry: Hashable, Sendable {
    public var kind: SourceMapEntryKind
    /// The line of the token's first scalar in the Mode C file, 1-based, counting the directive
    /// (so the first Mode B line is Mode C line 2).
    public var swiftLine: Int
    /// The column of the token's first scalar in its Mode C line, 1-based, in UTF-8 bytes (the
    /// compiler's unit).
    public var swiftColumn: Int
    /// The line of the Mode B token's first scalar, 1-based.
    public var gikhLine: Int
    /// The column of the Mode B token's first scalar, 1-based, in Unicode scalars
    /// (``TextPosition/column``: markers and points count).
    public var gikhColumn: Int
    /// The token's text in Mode C.
    public var swiftText: String
    /// The token's text in Mode B: the Yiddish word for a keyword, name, fallback or module.
    public var gikhText: String

    public init(
        kind: SourceMapEntryKind, swiftLine: Int, swiftColumn: Int, gikhLine: Int, gikhColumn: Int,
        swiftText: String, gikhText: String
    ) {
        self.kind = kind
        self.swiftLine = swiftLine
        self.swiftColumn = swiftColumn
        self.gikhLine = gikhLine
        self.gikhColumn = gikhColumn
        self.swiftText = swiftText
        self.gikhText = gikhText
    }
}

/// A line and a column, both 1-based. The column is in Unicode scalars when it is a `.gikh`
/// position.
public struct LineColumn: Hashable, Sendable, CustomStringConvertible {
    public var line: Int
    public var column: Int

    public init(line: Int, column: Int) {
        self.line = line
        self.column = column
    }

    /// `"<line>:<column>"`.
    public var description: String { "\(line):\(column)" }
}

/// A source map file that cannot be read back.
public enum SourceMapError: Error, Hashable, Sendable {
    /// `line` (1-based, in the map file) is not what the format allows there.
    case malformed(line: Int)
}

/// The source map of one Mode C file.
public struct SourceMap: Hashable, Sendable {
    /// The `.gikh` path, exactly as given to ``BToC/transpile(_:gikhPath:dictionaries:)``.
    public var gikhPath: String
    /// One entry per Mode C token, in Mode C order. Whitespace, line ends, and the directive line
    /// have no entry; bidi markers produce no Mode C token.
    public var entries: [SourceMapEntry]

    public init(gikhPath: String, entries: [SourceMapEntry]) {
        self.gikhPath = gikhPath
        self.entries = entries
    }

    /// The file name of the map written next to the Mode C file named `swiftFileName`: a trailing
    /// `.swift` is replaced by `.gikhmap`; any other name gets `.gikhmap` appended.
    /// `main.swift` → `main.gikhmap`.
    public static func fileName(forSwiftFile swiftFileName: String) -> String {
        fatalError("unimplemented: W04")
    }

    /// The file format (docs/b-to-c.md, "The source map file"), byte for byte.
    public func serialized() -> String {
        fatalError("unimplemented: W04")
    }

    /// Reads ``serialized()`` back. `parse(m.serialized()) == m` for every map. Throws
    /// ``SourceMapError/malformed(line:)`` for the first line that breaks the format.
    public static func parse(_ text: String) throws(SourceMapError) -> SourceMap {
        fatalError("unimplemented: W04")
    }

    /// The `.gikh` position of a compiler position (docs/b-to-c.md, "From a compiler position to
    /// a `.gikh` position"). `line` is the line the compiler reports, which `#sourceLocation` has
    /// already made a `.gikh` line; `swiftColumn` is the compiler's column (UTF-8 bytes in the
    /// Mode C line). Nil when that Mode C line has no entry.
    public func gikhPosition(line: Int, swiftColumn: Int) -> LineColumn? {
        fatalError("unimplemented: W04")
    }
}
