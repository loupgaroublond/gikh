// W04 skeleton: compiler diagnostics rewritten to point at the `.gikh` file, with Yiddish names
// (design doc, "Diagnostics and the source map"). Specification: docs/b-to-c.md ("Diagnostics").

/// Rewrites compiler output for builds that run through `gikh` (`gikh compile`).
public struct DiagnosticRewriter: Sendable {

    private struct File: Sendable {
        let map: SourceMap
        let path: [Unicode.Scalar]
        /// English run → Yiddish (docs/b-to-c.md §6.3 step 3): the map's fallback and module
        /// entries, then the keyword table (except words the file uses only as names), by exact
        /// scalars.
        let names: [[Unicode.Scalar]: String]
    }

    private let files: [File]

    /// `sourceMaps`: one per Mode C file of the build; a diagnostic is rewritten when its path is
    /// exactly one map's ``SourceMap/gikhPath``. `keywords`: dictionary 1, for English keyword
    /// spellings quoted in messages.
    public init(sourceMaps: [SourceMap], keywords: KeywordTable) {
        var keywordNames: [[Unicode.Scalar]: String] = [:]
        for row in keywords.rows { keywordNames[Array(row.english.unicodeScalars)] = row.yiddish }
        files = sourceMaps.map { map in
            // Every Yiddish text each English text stands for in this map.
            var seen: [[Unicode.Scalar]: [String]] = [:]
            // An inserted label (an empty `gikhText`, docs/b-to-c.md §5.1a) stands for no Mode B text.
            for entry in map.entries where (entry.kind == .fallback || entry.kind == .module) && !entry.gikhText.isEmpty {
                let key = Array(entry.swiftText.unicodeScalars)
                if !(seen[key] ?? []).contains(where: { HebrewText.sameScalars($0, entry.gikhText) }) {
                    seen[key, default: []].append(entry.gikhText)
                }
            }
            var names: [[Unicode.Scalar]: String] = [:]
            for (key, yiddish) in seen where yiddish.count == 1 { names[key] = yiddish[0] }
            // A key with two Yiddish texts is left out, and not taken from the keyword table either.
            // A keyword's English that this file uses as a name and never as a keyword is left as
            // the compiler wrote it (D-0039 item 2).
            var nameTexts: Set<[Unicode.Scalar]> = []
            var keywordTexts: Set<[Unicode.Scalar]> = []
            for entry in map.entries {
                if entry.kind == .name { nameTexts.insert(Array(entry.swiftText.unicodeScalars)) }
                if entry.kind == .keyword { keywordTexts.insert(Array(entry.swiftText.unicodeScalars)) }
            }
            names.merge(
                keywordNames.filter {
                    seen[$0.key] == nil && !(nameTexts.contains($0.key) && !keywordTexts.contains($0.key))
                }
            ) { mapped, _ in mapped }
            return File(map: map, path: Array(map.gikhPath.unicodeScalars), names: names)
        }
    }

    /// One line of compiler output, without its line end. A diagnostic line
    /// `<gikhPath>:<line>:<column>: <severity>: <message>` (severity `error`, `warning`, `note` or
    /// `remark`) comes back with the `.gikh` column and with quoted English names replaced by their
    /// Yiddish names; every other line comes back unchanged.
    public func rewrite(line: String) -> String {
        let scalars = Array(line.unicodeScalars)
        for file in files {
            guard scalars.count > file.path.count, scalars.starts(with: file.path), scalars[file.path.count] == ":",
                let diagnostic = Self.diagnostic(scalars[(file.path.count + 1)...])
            else { continue }
            let position = file.map.gikhPosition(line: diagnostic.line, swiftColumn: diagnostic.column)
                ?? LineColumn(line: diagnostic.line, column: diagnostic.column)
            return file.map.gikhPath + ":\(position.line):\(position.column): " + diagnostic.severity + ": "
                + Self.renamed(diagnostic.message, file.names)
        }
        return line
    }

    /// Every line of `output` through ``rewrite(line:)``. Line ends (`\n`, `\r\n`, `\r`) are kept
    /// exactly as they are.
    public func rewrite(output: String) -> String {
        var result = ""
        var line = String.UnicodeScalarView()
        var scalars = output.unicodeScalars.makeIterator()
        var pending = scalars.next()
        while let scalar = pending {
            pending = scalars.next()
            switch scalar {
            case "\r" where pending == "\n":
                result += rewrite(line: String(line)) + "\r\n"
                line = String.UnicodeScalarView()
                pending = scalars.next()
            case "\r", "\n":
                result += rewrite(line: String(line))
                result.unicodeScalars.append(scalar)
                line = String.UnicodeScalarView()
            default:
                line.append(scalar)
            }
        }
        if !line.isEmpty { result += rewrite(line: String(line)) }
        return result
    }

    // MARK: Parsing and renaming

    private struct Diagnostic {
        var line: Int
        var column: Int
        var severity: String
        var message: String
    }

    private static let severities = ["error", "warning", "note", "remark"]

    /// `N:K: S: <message>` after the path and its `:`.
    private static func diagnostic(_ rest: ArraySlice<Unicode.Scalar>) -> Diagnostic? {
        var i = rest.startIndex
        func number() -> Int? {
            let start = i
            while i < rest.endIndex, HebrewText.isASCIIDigit(rest[i]) { i += 1 }
            guard i > start else { return nil }
            return Int(HebrewText.string(rest[start..<i]))
        }
        func expect(_ text: String) -> Bool {
            let expected = Array(text.unicodeScalars)
            guard rest[i...].starts(with: expected) else { return false }
            i += expected.count
            return true
        }
        guard let line = number(), expect(":"), let column = number(), expect(": ") else { return nil }
        for severity in severities where expect(severity + ": ") {
            return Diagnostic(
                line: line, column: column, severity: severity, message: HebrewText.string(rest[i...]))
        }
        return nil
    }

    /// A scalar of a run (docs/b-to-c.md §6.3 step 3).
    private static func isRunScalar(_ s: Unicode.Scalar) -> Bool {
        if s == "_" || s == "$" || HebrewText.isASCIIDigit(s) || HebrewText.isASCIILetter(s) { return true }
        return s.value >= 0x80 && s.value != 0xA0 && !BidiMarker.isMarker(s)
    }

    /// Inside every `'…'` span, each maximal run that is a key of `names` replaced by its value.
    private static func renamed(_ message: String, _ names: [[Unicode.Scalar]: String]) -> String {
        let scalars = Array(message.unicodeScalars)
        var result = String.UnicodeScalarView()
        var i = 0
        while i < scalars.count {
            guard scalars[i] == "'" else {
                result.append(scalars[i])
                i += 1
                continue
            }
            // An unpaired last quote and everything after it stay as they are.
            guard let close = scalars[(i + 1)...].firstIndex(of: "'") else {
                result.append(contentsOf: scalars[i...])
                break
            }
            result.append("'")
            var j = i + 1
            while j < close {
                let startsRun = isRunScalar(scalars[j]) || (scalars[j] == "#" && j + 1 < close && isRunScalar(scalars[j + 1]))
                guard startsRun else {
                    result.append(scalars[j])
                    j += 1
                    continue
                }
                let start = j
                j += 1
                while j < close, isRunScalar(scalars[j]) { j += 1 }
                let run = Array(scalars[start..<j])
                if let yiddish = names[run] {
                    result.append(contentsOf: yiddish.unicodeScalars)
                } else {
                    result.append(contentsOf: run)
                }
            }
            result.append("'")
            i = close + 1
        }
        return String(result)
    }
}
