// W08 skeleton: `gikh audit --compiled`, the framework symbols a Gikh build uses in English
// (W08.3). Specification: docs/tooling.md §4 (cited as TL §N). Test plan: docs/w08-test-plan.md.

/// How an English name in Mode C is accounted for (TL §4.3).
public enum AuditStatus: String, Hashable, Sendable {
    /// Expected English: a fallback class with a `fallback` task (manifest `fallbackTasks`), a
    /// requirement or override implementation, or a dictionary-5 macro.
    case fallback
    /// ביבליאטעק has a wrapper, but Mode C still uses the English name: an A→B or B→C gap.
    case wrapped
    /// ביבליאטעק does not cover it and no task tracks it.
    case uncovered
}

/// One line of an audit.
public struct AuditEntry: Hashable, Sendable {
    public var symbol: ResolvedSymbol
    public var status: AuditStatus
    /// The first use as `<.gikh path relative to the project>:<line>` (TL §4.2).
    public var firstUse: String
    /// The NOTE column (TL §4.4).
    public var note: String

    public init(symbol: ResolvedSymbol, status: AuditStatus, firstUse: String, note: String) {
        self.symbol = symbol
        self.status = status
        self.firstUse = firstUse
        self.note = note
    }
}

/// The audit of one build (TL §4).
public struct AuditReport: Hashable, Sendable {
    public var label: String
    /// Sorted by namespace, signature text, kind (Unicode scalars).
    public var entries: [AuditEntry]

    public init(label: String, entries: [AuditEntry]) {
        self.label = label
        self.entries = entries
    }

    /// Builds the audit (TL §4.2–§4.4).
    ///
    /// - `occurrences`: every non-system unit of the build's index store, files relative to the
    ///   build directory when inside it.
    /// - `modeCFiles`: each Mode C file of the build (relative path as in `occurrences`) → the
    ///   `.gikh` file it was generated from, relative to the project. Read by the CLI from the
    ///   first line of each Mode C file (`#sourceLocation(file: "…", line: 1)`).
    /// - `table`, `config`, `manifest`, `macros`: as for `gikh scan`.
    public static func build(
        label: String, occurrences: [IndexOccurrence], modeCFiles: [String: String],
        table: SymbolGraphTable, config: BibliotekConfig, manifest: BibliotekManifest,
        macros: [MacroSelectorDictionary.Entry]
    ) -> AuditReport {
        fatalError("unimplemented: W08")
    }

    /// The report text (TL §4.4), byte for byte.
    public var text: String {
        fatalError("unimplemented: W08")
    }

    /// True if any entry is ``AuditStatus/uncovered`` (the command then exits 1).
    public var hasUncovered: Bool {
        fatalError("unimplemented: W08")
    }
}
