// W06: how `gikh to-yiddish` adds entries to a project's `לעקסיקאן.yaml` (dictionary 3).
// Specification: docs/a-to-b.md §5 (cited as AB). Tests: docs/w06-test-plan.md.

/// Why entries could not be appended to a project dictionary.
public enum ProjectDictionaryWriteError: Error, Hashable, Sendable {
    /// `names` is not the last top-level key of the existing text, or is written `names: []`, so
    /// appended lines would not be entries of it.
    case cannotAppend
    /// The text with the entries appended does not load (``ProjectDictionary/load(_:)``'s error).
    case invalidResult(GikhError)
}

extension ProjectDictionary {

    /// The note A→B writes on every entry it adds (AB §5.2).
    public static let additionNote = "Added by gikh to-yiddish: its Yiddish has more than one English reading."

    /// The text of a project dictionary with `additions` appended (AB §5.3), byte for byte:
    ///
    /// - `existing` nil: `format: 1\nnames:\n` followed by the entries;
    /// - otherwise `existing`, plus `\n` if it does not end with one, followed by the entries.
    ///
    /// Each entry is four lines:
    ///
    /// ```
    ///   - namespace: <namespace>
    ///     english: "<english signature>"
    ///     yiddish: "<yiddish signature>"
    ///     note: "<additionNote>"
    /// ```
    ///
    /// Throws ``ProjectDictionaryWriteError/cannotAppend`` when `names` is not the last top-level
    /// key of `existing` or is `names: []`, and ``ProjectDictionaryWriteError/invalidResult(_:)``
    /// when the result does not load.
    public static func appending(
        _ additions: [DictionaryEntry], to existing: String?
    ) throws(ProjectDictionaryWriteError) -> String {
        var text: String
        if let existing {
            guard namesIsTheOpenLastKey(existing) else { throw .cannotAppend }
            text = existing
            if !existing.isEmpty, existing.unicodeScalars.last != "\n" { text += "\n" }
        } else {
            text = "format: 1\nnames:\n"
        }
        for entry in additions {
            text += "  - namespace: \(entry.namespace.path)\n"
            text += "    english: \(quoted(entry.english.text))\n"
            text += "    yiddish: \(quoted(entry.yiddish.text))\n"
            text += "    note: \(quoted(additionNote))\n"
        }
        // With nothing appended there is nothing to check (`format: 1\nnames:\n` alone has an
        // empty `names` value, which the loader does not accept as a list).
        guard !additions.isEmpty else { return text }
        do {
            _ = try ProjectDictionary.load(SourceText(text: text, file: fileName))
        } catch {
            throw .invalidResult(error)
        }
        return text
    }

    /// A YAML double-quoted scalar: `\` and `"` escaped, every other scalar as is.
    private static func quoted(_ text: String) -> String {
        var result = String.UnicodeScalarView()
        result.append("\"")
        for scalar in text.unicodeScalars {
            if scalar == "\\" || scalar == "\"" { result.append("\\") }
            result.append(scalar)
        }
        result.append("\"")
        return String(result)
    }

    /// True if the last top-level key of `text` is `names`, written `names:` with nothing after the
    /// colon but spaces or a comment (so lines appended after the text are items of its list).
    /// Top-level keys are the lines that start with neither a space, a tab, `#`, `-` nor a line end.
    private static func namesIsTheOpenLastKey(_ text: String) -> Bool {
        var lastKeyLine: Substring?
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            guard let first = line.unicodeScalars.first else { continue }
            switch first {
            case " ", "\t", "#", "-", "\r": continue
            default: lastKeyLine = line
            }
        }
        guard var line = lastKeyLine, line.hasPrefix("names:") else { return false }
        line = line.dropFirst("names:".count)
        let rest = line.drop { $0 == " " || $0 == "\t" }
        return rest.isEmpty || rest == "\r" || rest.hasPrefix("#")
    }
}
