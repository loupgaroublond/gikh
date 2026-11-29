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
        let scalars = Array(swiftFileName.unicodeScalars)
        let suffix = Array(".swift".unicodeScalars)
        if scalars.count >= suffix.count, Array(scalars.suffix(suffix.count)) == suffix {
            return HebrewText.string(scalars.dropLast(suffix.count)) + ".gikhmap"
        }
        return swiftFileName + ".gikhmap"
    }

    /// The first line of every map file.
    static let header = "gikh-source-map 1"

    /// The file format (docs/b-to-c.md, "The source map file"), byte for byte.
    public func serialized() -> String {
        var text = Self.header + "\n" + "gikh\t" + Self.escaped(gikhPath) + "\n"
        for entry in entries {
            text += "\(entry.swiftLine)\t\(entry.swiftColumn)\t\(entry.gikhLine)\t\(entry.gikhColumn)\t"
            text += entry.kind.rawValue + "\t" + Self.escaped(entry.swiftText) + "\t" + Self.escaped(entry.gikhText) + "\n"
        }
        return text
    }

    /// Reads ``serialized()`` back. `parse(m.serialized()) == m` for every map. Throws
    /// ``SourceMapError/malformed(line:)`` for the first line that breaks the format.
    public static func parse(_ text: String) throws(SourceMapError) -> SourceMap {
        // Lines split at line feeds only (a raw carriage return is never written; it is escaped).
        let lines = text.unicodeScalars.split(separator: "\n", omittingEmptySubsequences: false)
            .map { Array($0) }
        // `lines.last` is what follows the final line feed: it must be empty.
        let complete = lines.count - 1
        func line(_ number: Int) throws(SourceMapError) -> [Unicode.Scalar] {
            guard number <= complete else { throw .malformed(line: number) }
            return lines[number - 1]
        }
        guard try line(1) == Array(header.unicodeScalars) else { throw .malformed(line: 1) }
        let pathFields = try line(2).split(separator: "\t", omittingEmptySubsequences: false)
        guard pathFields.count == 2, Array(pathFields[0]) == Array("gikh".unicodeScalars),
            let gikhPath = unescaped(pathFields[1])
        else { throw .malformed(line: 2) }
        var entries: [SourceMapEntry] = []
        var number = 3
        while number <= complete {
            guard let entry = entry(lines[number - 1]) else { throw .malformed(line: number) }
            entries.append(entry)
            number += 1
        }
        guard lines[lines.count - 1].isEmpty else { throw .malformed(line: lines.count) }
        return SourceMap(gikhPath: gikhPath, entries: entries)
    }

    /// The `.gikh` position of a compiler position (docs/b-to-c.md, "From a compiler position to
    /// a `.gikh` position"). `line` is the line the compiler reports, which `#sourceLocation` has
    /// already made a `.gikh` line; `swiftColumn` is the compiler's column (UTF-8 bytes in the
    /// Mode C line). Nil when that Mode C line has no entry.
    public func gikhPosition(line: Int, swiftColumn: Int) -> LineColumn? {
        let target = ModeCPosition(line: line + BToC.headerLineCount, column: swiftColumn)
        // The last entry that starts at or before the target (entries are in Mode C order).
        var low = 0
        var high = entries.count
        while low < high {
            let mid = (low + high) / 2
            if Self.start(of: entries[mid]) <= target { low = mid + 1 } else { high = mid }
        }
        if low > 0 {
            let entry = entries[low - 1]
            let end = Self.end(of: entry)
            // 1. Inside the entry.
            if target < end {
                guard HebrewText.sameScalars(entry.swiftText, entry.gikhText) else {
                    return LineColumn(line: entry.gikhLine, column: entry.gikhColumn)
                }
                var swift = Self.start(of: entry)
                var gikh = ModeCPosition(line: entry.gikhLine, column: entry.gikhColumn)
                for scalar in entry.swiftText.unicodeScalars {
                    guard swift < target else { break }
                    swift.advance(over: scalar, unitsPerScalar: ModeCPosition.utf8Count)
                    gikh.advance(over: scalar, unitsPerScalar: ModeCPosition.scalarCount)
                }
                return LineColumn(line: gikh.line, column: gikh.column)
            }
        }
        // 2. Before the next entry on the same line.
        if low < entries.count, entries[low].swiftLine == target.line {
            return LineColumn(line: entries[low].gikhLine, column: entries[low].gikhColumn)
        }
        // 3. After the last entry that ends on the line.
        if low > 0, Self.end(of: entries[low - 1]).line == target.line {
            let entry = entries[low - 1]
            var gikh = ModeCPosition(line: entry.gikhLine, column: entry.gikhColumn)
            for scalar in entry.gikhText.unicodeScalars {
                gikh.advance(over: scalar, unitsPerScalar: ModeCPosition.scalarCount)
            }
            return LineColumn(line: gikh.line, column: gikh.column)
        }
        // 4. No entry touches the line.
        return nil
    }

    // MARK: Helpers

    private static func start(of entry: SourceMapEntry) -> ModeCPosition {
        ModeCPosition(line: entry.swiftLine, column: entry.swiftColumn)
    }

    private static func end(of entry: SourceMapEntry) -> ModeCPosition {
        var position = start(of: entry)
        position.advance(over: entry.swiftText)
        return position
    }

    /// `\` as `\\`, tab as `\t`, line feed as `\n`, carriage return as `\r`.
    private static func escaped(_ text: String) -> String {
        var result = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            switch scalar {
            case "\\": result.append(contentsOf: "\\\\".unicodeScalars)
            case "\t": result.append(contentsOf: "\\t".unicodeScalars)
            case "\n": result.append(contentsOf: "\\n".unicodeScalars)
            case "\r": result.append(contentsOf: "\\r".unicodeScalars)
            default: result.append(scalar)
            }
        }
        return String(result)
    }

    /// The inverse of ``escaped(_:)``; nil for an unknown escape or a lone `\`.
    private static func unescaped<S: Collection>(_ field: S) -> String? where S.Element == Unicode.Scalar {
        var result = String.UnicodeScalarView()
        var iterator = field.makeIterator()
        while let scalar = iterator.next() {
            guard scalar == "\\" else {
                result.append(scalar)
                continue
            }
            switch iterator.next() {
            case "\\": result.append("\\")
            case "t": result.append("\t")
            case "n": result.append("\n")
            case "r": result.append("\r")
            default: return nil
            }
        }
        return String(result)
    }

    /// A positive decimal number with no leading zero.
    private static func number<S: Collection>(_ field: S) -> Int? where S.Element == Unicode.Scalar {
        guard let first = field.first, first != "0", field.allSatisfy(HebrewText.isASCIIDigit) else { return nil }
        return Int(HebrewText.string(field))
    }

    private static func entry(_ line: [Unicode.Scalar]) -> SourceMapEntry? {
        let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
        guard fields.count == 7,
            let swiftLine = number(fields[0]), let swiftColumn = number(fields[1]),
            let gikhLine = number(fields[2]), let gikhColumn = number(fields[3]),
            let kind = SourceMapEntryKind(rawValue: HebrewText.string(fields[4])),
            let swiftText = unescaped(fields[5]), let gikhText = unescaped(fields[6])
        else { return nil }
        return SourceMapEntry(
            kind: kind, swiftLine: swiftLine, swiftColumn: swiftColumn, gikhLine: gikhLine,
            gikhColumn: gikhColumn, swiftText: swiftText, gikhText: gikhText)
    }
}
