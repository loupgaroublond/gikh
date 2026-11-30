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
        AuditBuilder.build(
            label: label, occurrences: occurrences, modeCFiles: modeCFiles, table: table, config: config,
            manifest: manifest, macros: macros)
    }

    /// The report text (TL §4.4), byte for byte.
    public var text: String {
        let fallback = entries.filter { $0.status == .fallback }.count
        let wrapped = entries.filter { $0.status == .wrapped }.count
        let uncovered = entries.filter { $0.status == .uncovered }.count
        var lines = [
            "gikh audit: \(label): \(entries.count) symbols used in English in Mode C: \(fallback) fallback, "
                + "\(wrapped) wrapped, \(uncovered) uncovered"
        ]
        if !entries.isEmpty {
            lines.append("")
            lines += ToolingText.table(
                entries.map { entry in
                    [
                        entry.status.rawValue, entry.symbol.namespace.path, entry.symbol.english.text,
                        entry.symbol.kind.rawValue, String(entry.symbol.uses.count), entry.firstUse, entry.note,
                    ]
                }, padded: 6)
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// True if any entry is ``AuditStatus/uncovered`` (the command then exits 1).
    public var hasUncovered: Bool {
        entries.contains { $0.status == .uncovered }
    }
}

// MARK: - Internal (TL §4.2, §4.3)

enum AuditBuilder {
    static func build(
        label: String, occurrences: [IndexOccurrence], modeCFiles: [String: String], table: SymbolGraphTable,
        config: BibliotekConfig, manifest: BibliotekManifest, macros: [MacroSelectorDictionary.Entry]
    ) -> AuditReport {
        let isModeC: (String) -> Bool = { modeCFiles[$0] != nil }
        let excluded = IndexResolution.declaredUSRs(in: occurrences, isProjectFile: isModeC)
            .union(IndexResolution.declaredUSRs(in: occurrences, modules: Set(manifest.modules.map(\.compiled))))
        let uses = IndexResolver.uses(occurrences: occurrences, isProjectFile: isModeC, excludedUSRs: excluded)
        let symbols = IndexResolver.aggregate(
            uses: uses, table: table, config: config, fileLabel: { modeCFiles[$0] ?? $0 }, lineOffset: -1)
        let lookup = ScanClassifier.Lookup(manifest: manifest, macros: macros)
        var entries: [AuditEntry] = []
        for symbol in ResolvedOrder.sorted(symbols, byGroup: false) {
            if symbol.kind == .initializer, (symbol.english.argumentLabels ?? []).allSatisfy({ $0 == "_" }) { continue }
            guard let (status, note) = classify(symbol, lookup: lookup, tasks: manifest.fallbackTasks) else { continue }
            let first = symbol.uses.first.map { "\($0.file):\($0.line)" } ?? ""
            entries.append(AuditEntry(symbol: symbol, status: status, firstUse: first, note: note))
        }
        return AuditReport(label: label, entries: entries)
    }

    /// TL §4.3, first match; nil for a symbol that is left out.
    static func classify(
        _ symbol: ResolvedSymbol, lookup: ScanClassifier.Lookup, tasks: [FallbackClass: String]
    ) -> (AuditStatus, String)? {
        let k = ScanClassifier.key(symbol.namespace.path, symbol.english.text)
        if symbol.unresolved { return (.uncovered, "unresolved") }
        if symbol.kind == .macro {
            if let macro = lookup.macroBaseNames[symbol.english.baseName] {
                return (.fallback, "dictionary 5; fallback: macro (task \(macro.task))")
            }
            return (.uncovered, "not-in-dictionary-5")
        }
        if symbol.group == nil { return (.uncovered, "no-group") }
        if let context = symbol.contexts.sorted().first {
            let fallbackClass: FallbackClass = context == .requirement ? .requirement : .override
            if let task = tasks[fallbackClass] {
                let base = lookup.entries[k] != nil ? "wrapped" : "not-selected"
                return (.fallback, "\(base); fallback: \(fallbackClass.rawValue) (task \(task))")
            }
            return (.uncovered, "fallback: \(fallbackClass.rawValue) (no task)")
        }
        if lookup.entries[k] != nil { return (.wrapped, "wrapped") }
        if let unwrapped = lookup.unwrapped[k] {
            if unwrapped.reason == .noRenameNeeded { return nil }
            if let fallbackClass = unwrapped.fallback, let task = tasks[fallbackClass] {
                return (.fallback, "\(unwrapped.reason.rawValue); fallback: \(fallbackClass.rawValue) (task \(task))")
            }
            return (.uncovered, unwrapped.reason.rawValue)
        }
        return (.uncovered, "not-selected")
    }
}

extension AuditReport {
    /// The occurrences of `occurrences` without the initializer calls of Mode C files that spell
    /// none of the initializer's labels (implementation choice, docs/tooling.md §9): `״קאַפּסל()`
    /// calls `Capsule.init(style:)` through its default argument, and `״האַ־קופּע { … }` calls
    /// `HStack.init(alignment:spacing:content:)` through a trailing closure; neither writes an
    /// English name, so neither is English in Mode C. `modeCTexts` maps a Mode C file (as in
    /// `occurrences`) to its text; occurrences of other files are kept.
    public static func droppingUnspelledInitializers(
        _ occurrences: [IndexOccurrence], modeCTexts: [String: String]
    ) -> [IndexOccurrence] {
        var lines: [String: [[Unicode.Scalar]]] = [:]
        return occurrences.filter { o in
            guard o.kind == 22, o.roles.contains(.reference), !o.roles.contains(.implicit),
                let text = modeCTexts[o.file], let signature = try? Signature(parsing: o.name)
            else { return true }
            let labels = Set((signature.argumentLabels ?? []).filter { $0 != "_" })
            if labels.isEmpty { return true }
            if lines[o.file] == nil {
                lines[o.file] = ToolingText.split(text, on: "\n").map { Array($0.unicodeScalars) }
            }
            return !AuditSpelling.spelledLabels(in: lines[o.file]!, line: o.line, utf8Column: o.column).isDisjoint(with: labels)
        }
    }
}

enum AuditSpelling {
    /// The `label:` names written at depth 1 of the argument list that follows the name at
    /// (line, column) (1-based, UTF-8 column), up to its closing parenthesis.
    static func spelledLabels(in lines: [[Unicode.Scalar]], line: Int, utf8Column: Int) -> Set<String> {
        guard line >= 1, line <= lines.count else { return [] }
        // Flatten from the start position.
        var scalars: [Unicode.Scalar] = []
        var bytes = 0
        var started = false
        for (index, current) in lines[(line - 1)...].enumerated() {
            if index == 0 {
                for s in current {
                    if !started, bytes >= utf8Column - 1 { started = true }
                    if started { scalars.append(s) }
                    bytes += String(s).utf8.count
                }
            } else {
                scalars.append("\n")
                scalars += current
            }
            if scalars.count > 20_000 { break }
        }
        var i = 0
        // Skip the name (identifier scalars, ״, ־, marks, `.`).
        while i < scalars.count, !"( {\n\t".unicodeScalars.contains(scalars[i]) { i += 1 }
        while i < scalars.count, scalars[i] == " " || scalars[i] == "\t" { i += 1 }
        guard i < scalars.count, scalars[i] == "(" else { return [] }
        var depth = 0
        var labels: Set<String> = []
        var inString = false
        var word: [Unicode.Scalar] = []
        var wordStartsArgument = true
        var previousSignificant: Unicode.Scalar = "("
        while i < scalars.count {
            let s = scalars[i]
            if inString {
                if s == "\\" { i += 2; continue }
                if s == "\"" { inString = false }
                i += 1
                continue
            }
            switch s {
            case "\"": inString = true
            case "(", "[", "{":
                depth += 1
            case ")", "]", "}":
                depth -= 1
                if depth == 0 { return labels }
            case ":":
                if depth == 1, !word.isEmpty, wordStartsArgument { labels.insert(HebrewText.string(word[...])) }
            default: break
            }
            if s.properties.isAlphabetic || s == "_" || HebrewText.isASCIIDigit(s) {
                if word.isEmpty { wordStartsArgument = previousSignificant == "(" || previousSignificant == "," }
                word.append(s)
            } else {
                word = []
                if s != " " && s != "\t" && s != "\n" { previousSignificant = s }
            }
            if s.properties.isAlphabetic || s == "_" { previousSignificant = "a" }
            i += 1
        }
        return labels
    }
}
