// W06 skeleton: how `gikh to-yiddish` adds entries to a project's `לעקסיקאן.yaml` (dictionary 3).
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
        fatalError("unimplemented: W06")
    }
}
