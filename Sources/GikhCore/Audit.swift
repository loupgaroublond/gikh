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
    /// The English labels an initializer call spells (D-0072 item 2): the `label:` names at depth
    /// 1 of the argument list after the name at (line, column) (1-based, UTF-8 column), and the
    /// labels of the trailing closures after the first one, which may start on a later line
    /// (D-0083 item 1). Before the argument list it skips the callee (a name with a generic
    /// argument list `<…>`, or type sugar `[T]` / `[K: V]`, then `?`: D-0083 item 2) and an
    /// explicit `.init`. Comments, string literals
    /// (raw, multi-line, with interpolations) and nested brackets are skipped as units, so a `)`
    /// or `:` inside them is not read as part of the call.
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
        var lexer = CallLexer(scalars: scalars)
        return lexer.callLabels()
    }
}

/// A forward reader over the text of one call, enough of Swift's lexical structure to find the
/// labels a call spells (``AuditSpelling``).
struct CallLexer {
    let scalars: [Unicode.Scalar]
    var i = 0

    init(scalars: [Unicode.Scalar]) { self.scalars = scalars }

    func at(_ offset: Int = 0) -> Unicode.Scalar? {
        let k = i + offset
        return k >= 0 && k < scalars.count ? scalars[k] : nil
    }

    static func isIdentifier(_ s: Unicode.Scalar) -> Bool {
        if s == "_" || s == "`" || s == "\u{05F4}" || s == "\u{05BE}" { return true }
        if s.properties.isAlphabetic || HebrewText.isASCIIDigit(s) { return true }
        switch s.properties.generalCategory {
        case .nonspacingMark, .spacingMark, .enclosingMark, .decimalNumber: return true
        default: return false
        }
    }

    /// Skips spaces, tabs, comments and (if `newlines`) line ends. A line comment always stops
    /// before its line end.
    mutating func skipTrivia(newlines: Bool) {
        while let s = at() {
            if s == " " || s == "\t" || s == "\r" || (newlines && s == "\n") {
                i += 1
            } else if s == "/", at(1) == "/" {
                while let c = at(), c != "\n" { i += 1 }
            } else if s == "/", at(1) == "*" {
                i += 2
                var depth = 1
                while depth > 0, let c = at() {
                    if c == "/", at(1) == "*" {
                        depth += 1
                        i += 2
                    } else if c == "*", at(1) == "/" {
                        depth -= 1
                        i += 2
                    } else {
                        i += 1
                    }
                }
            } else {
                return
            }
        }
    }

    /// True if a string literal starts here (`"`, or `#`… then `"`).
    func atString() -> Bool {
        var k = 0
        while at(k) == "#" { k += 1 }
        return at(k) == "\""
    }

    /// Skips a string literal starting here: raw (`#"…"#`), multi-line (`"""…"""`), with
    /// escapes and interpolations (`\(…)`, `\#(…)`).
    mutating func skipString() {
        var hashes = 0
        while at() == "#" {
            hashes += 1
            i += 1
        }
        let multiLine = at() == "\"" && at(1) == "\"" && at(2) == "\""
        i += multiLine ? 3 : 1
        func closesHere(_ lexer: CallLexer) -> Int? {
            let quotes = multiLine ? 3 : 1
            for q in 0..<quotes where lexer.at(q) != "\"" { return nil }
            for h in 0..<hashes where lexer.at(quotes + h) != "#" { return nil }
            return quotes + hashes
        }
        while let s = at() {
            if s == "\\" {
                var k = 1
                var matched = true
                for _ in 0..<hashes {
                    if at(k) != "#" { matched = false; break }
                    k += 1
                }
                if matched {
                    i += k
                    if at() == "(" { skipGroup() } else if at() != nil { i += 1 }
                    continue
                }
                i += 1
                continue
            }
            if let length = closesHere(self) {
                i += length
                return
            }
            if s == "\n", !multiLine { return }
            i += 1
        }
    }

    /// Skips a bracketed group starting at its opener (`(`, `[`, `{`), up to its closer.
    mutating func skipGroup() {
        var depth = 0
        while let s = at() {
            if atString() { skipString(); continue }
            if s == "/", at(1) == "/" || at(1) == "*" { skipTrivia(newlines: false); continue }
            switch s {
            case "(", "[", "{": depth += 1
            case ")", "]", "}":
                depth -= 1
                if depth <= 0 {
                    i += 1
                    return
                }
            default: break
            }
            i += 1
        }
    }

    /// Reads an identifier here (backticks removed), or nil.
    mutating func identifier() -> String? {
        var word: [Unicode.Scalar] = []
        while let s = at(), Self.isIdentifier(s) {
            if s != "`" { word.append(s) }
            i += 1
        }
        return word.isEmpty ? nil : HebrewText.string(word[...])
    }

    /// Skips a generic argument list starting at `<`.
    mutating func skipGenericArguments() {
        var depth = 0
        while let s = at() {
            if s == "-", at(1) == ">" {
                i += 2
                continue
            }
            switch s {
            case "<": depth += 1
            case ">":
                depth -= 1
                if depth == 0 {
                    i += 1
                    return
                }
            case "(", "[":
                skipGroup()
                continue
            case "{", ")", "]", "}", "\n", "=", ";": return  // not a generic argument list
            default: break
            }
            i += 1
        }
    }

    /// The labels of the call starting at its callee (see ``AuditSpelling/spelledLabels``): a
    /// name, or type sugar (`[T]`, `[K: V]`), either one possibly followed by `?` (`T?`).
    mutating func callLabels() -> Set<String> {
        if at() == "[" {
            // Type sugar (D-0083 item 2): the index records the initializer at the `[`. The
            // bracket is skipped as a unit, so a tuple type's element labels inside it are not
            // read as the call's.
            skipGroup()
        } else {
            guard identifier() != nil else { return [] }
            skipTrivia(newlines: false)
            if at() == "<" {
                skipGenericArguments()
            }
        }
        // Optional sugar: `?` directly after the type (after a space it is the ternary operator).
        if let previous = at(-1), previous != " ", previous != "\t", previous != "\n", previous != "\r" {
            while at() == "?" { i += 1 }
        }
        skipTrivia(newlines: false)
        if at() == ".", at(1) == "i", at(2) == "n", at(3) == "i", at(4) == "t" {
            i += 1
            _ = identifier()
            skipTrivia(newlines: false)
        }
        var labels: Set<String> = []
        if at() == "(" {
            labels = argumentLabels()
        }
        // The first trailing closure may start on a later line, as Swift parses it (D-0083
        // item 1). An argument list may not: a `(` on a later line starts another expression.
        skipTrivia(newlines: true)
        guard at() == "{" else { return labels }
        skipGroup()
        // Further trailing closures: `label: { … }`, each possibly on a new line.
        while true {
            skipTrivia(newlines: true)
            let mark = i
            guard let label = identifier() else { break }
            skipTrivia(newlines: false)
            guard at() == ":" else { i = mark; break }
            i += 1
            skipTrivia(newlines: true)
            guard at() == "{" else { i = mark; break }
            labels.insert(label)
            skipGroup()
        }
        return labels
    }

    /// The labels at depth 1 of the argument list starting at `(`; ends after its `)`.
    mutating func argumentLabels() -> Set<String> {
        var labels: Set<String> = []
        i += 1
        var argumentStart = true
        while true {
            skipTrivia(newlines: true)
            guard let s = at() else { return labels }
            if s == ")" {
                i += 1
                return labels
            }
            if atString() {
                skipString()
                argumentStart = false
            } else if s == "(" || s == "[" || s == "{" {
                skipGroup()
                argumentStart = false
            } else if Self.isIdentifier(s) {
                let wasStart = argumentStart
                let word = identifier()
                argumentStart = false
                let mark = i
                skipTrivia(newlines: true)
                if wasStart, at() == ":", let word {
                    labels.insert(word)
                    i += 1
                } else {
                    i = mark
                }
            } else {
                argumentStart = s == ","
                i += 1
            }
        }
    }
}
