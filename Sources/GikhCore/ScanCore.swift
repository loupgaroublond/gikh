// Internal: classification and the three formats of `gikh scan` (docs/tooling.md §3.5–§3.7).

enum ScanClassifier {
    static func key(_ namespace: String, _ signature: String) -> String { namespace + "\u{0}" + signature }

    /// The manifest and dictionary 5 as lookup tables.
    struct Lookup {
        var entries: [String: ManifestEntry] = [:]
        var unwrapped: [String: UnwrappedSymbol] = [:]
        /// Signatures (and, for `?.T`, the last namespace component) of covered symbols.
        var coveredSignatures: [String: [String]] = [:]
        var macroBaseNames: [String: MacroSelectorDictionary.Entry] = [:]
        var known: Set<String>?

        init(_ dictionaries: ScanDictionaries) {
            self.init(manifest: dictionaries.manifest, macros: dictionaries.macros)
            known = dictionaries.lexicon.map { Set($0.entries.compactMap(\.english)) }
        }

        init(manifest: BibliotekManifest, macros: [MacroSelectorDictionary.Entry]) {
            for entry in manifest.entries {
                let k = ScanClassifier.key(entry.namespace.path, entry.english.text)
                if entries[k] == nil { entries[k] = entry }
                coveredSignatures[entry.english.text, default: []].append(entry.namespace.path)
            }
            for symbol in manifest.unwrapped {
                let k = ScanClassifier.key(symbol.namespace.path, symbol.english.text)
                if unwrapped[k] == nil { unwrapped[k] = symbol }
                if symbol.reason == .noRenameNeeded {
                    coveredSignatures[symbol.english.text, default: []].append(symbol.namespace.path)
                }
            }
            for macro in macros
            where BibliotekRules.sameScalars(macro.entry.namespace.path, MacroSelectorDictionary.macroNamespace.path) {
                let base = macro.entry.english.baseName
                if macroBaseNames[base] == nil { macroBaseNames[base] = macro }
            }
        }
    }

    static func build(label: String, resolution: SymbolResolution, dictionaries: ScanDictionaries) -> ScanReport {
        let lookup = Lookup(dictionaries)
        let entries = resolution.symbols.map { symbol in
            resolution.precision == .syntactic
                ? syntacticEntry(symbol, lookup: lookup) : indexEntry(symbol, lookup: lookup)
        }
        return ScanReport(label: label, precision: resolution.precision, entries: sortedEntries(entries))
    }

    static func sortedEntries(_ entries: [ScanEntry]) -> [ScanEntry] {
        entries.sorted { ResolvedOrder.less($0.symbol, $1.symbol) }
    }

    static func isSelectable(_ symbol: ResolvedSymbol) -> Bool {
        !symbol.unresolved && symbol.kind != .macro && symbol.group != nil && !symbol.namespace.path.hasPrefix("?")
            && !symbol.namespace.path.hasPrefix("#")
    }

    static func indexEntry(_ symbol: ResolvedSymbol, lookup: Lookup) -> ScanEntry {
        var status = ScanStatus.untranslated
        var reason: String
        var fallback: [FallbackClass] = []
        var words: [String]? = nil
        let k = key(symbol.namespace.path, symbol.english.text)
        if symbol.unresolved {
            reason = "unresolved"
        } else if symbol.kind == .macro {
            if lookup.macroBaseNames[symbol.english.baseName] != nil {
                status = .covered
                reason = "dictionary 5"
            } else {
                reason = "not-in-dictionary-5"
            }
        } else if symbol.group == nil {
            reason = "no-group"
        } else if let entry = lookup.entries[k] {
            status = .covered
            reason = "wrapped"
            fallback = entry.fallback
        } else if let unwrapped = lookup.unwrapped[k] {
            if unwrapped.reason == .noRenameNeeded {
                status = .covered
                reason = unwrapped.reason.rawValue
            } else {
                reason = unwrapped.reason.rawValue
                fallback = unwrapped.fallback.map { [$0] } ?? []
                words = unwrapped.words
            }
        } else {
            reason = "not-selected"
        }
        if ["not-selected", "no-group", "unresolved"].contains(reason), let known = lookup.known {
            words = missingWords(of: symbol.english, known: known)
        }
        return ScanEntry(
            symbol: symbol, status: status, reason: reason, fallback: fallback, words: words ?? [],
            selectable: isSelectable(symbol))
    }

    static func syntacticEntry(_ symbol: ResolvedSymbol, lookup: Lookup) -> ScanEntry {
        let covered: Bool
        let path = symbol.namespace.path
        if symbol.kind == .macro {
            covered = lookup.macroBaseNames[symbol.english.baseName] != nil
        } else if path == "?" {
            covered = lookup.coveredSignatures[symbol.english.text] != nil
        } else {
            let type = String(path.dropFirst(2))
            covered = (lookup.coveredSignatures[symbol.english.text] ?? []).contains { namespace in
                BibliotekRules.sameScalars(ToolingText.split(namespace, on: ".").last ?? "", type)
            }
        }
        var words: [String] = []
        if !covered, let known = lookup.known { words = missingWords(of: symbol.english, known: known) }
        return ScanEntry(
            symbol: symbol, status: covered ? .covered : .untranslated, reason: "syntactic", fallback: [], words: words,
            selectable: false)
    }

    // MARK: Words (TL §3.5.2)

    static func missingWords(of signature: Signature, known: Set<String>) -> [String] {
        var names: [String] = []
        if signature.baseName != "init", signature.baseName != "subscript", !signature.baseName.isEmpty {
            names.append(signature.baseName)
        }
        names += (signature.argumentLabels ?? []).filter { $0 != "_" }
        var result: [String] = []
        for name in names {
            for part in ToolingText.split(name, on: "_") {
                for key in lookupKeys(part) where !known.contains(key) && !result.contains(key) {
                    result.append(key)
                }
            }
        }
        return result
    }

    /// The lookup keys of one `_`-free part (docs/lexicon-format.md §5.1 step 2): lower words as
    /// they are, capitalized words lower-cased, acronyms as they are; digits skipped.
    static func lookupKeys(_ part: String) -> [String] {
        enum Run { case lower, upper, digit, other }
        func run(_ s: Unicode.Scalar) -> Run {
            HebrewText.isASCIILower(s) ? .lower : HebrewText.isASCIIUpper(s) ? .upper : HebrewText.isASCIIDigit(s) ? .digit : .other
        }
        var runs: [(kind: Run, text: [Unicode.Scalar])] = []
        for scalar in part.unicodeScalars {
            let kind = run(scalar)
            if kind == .other {
                runs.append((.other, []))
                continue
            }
            if let last = runs.last, last.kind == kind {
                runs[runs.count - 1].text.append(scalar)
            } else {
                runs.append((kind, [scalar]))
            }
        }
        var keys: [String] = []
        var i = 0
        while i < runs.count {
            let current = runs[i]
            switch current.kind {
            case .digit, .other: break
            case .lower: keys.append(HebrewText.string(current.text[...]))
            case .upper:
                if i + 1 < runs.count, runs[i + 1].kind == .lower {
                    if current.text.count >= 2 {
                        let head = Array(current.text.dropLast())
                        let text = HebrewText.string(head[...])
                        keys.append(head.count >= 2 ? text : text.lowercased())
                    }
                    keys.append(HebrewText.string(([current.text.last!] + runs[i + 1].text)[...]).lowercased())
                    i += 1
                } else {
                    let text = HebrewText.string(current.text[...])
                    keys.append(current.text.count >= 2 ? text : text.lowercased())
                }
            }
            i += 1
        }
        return keys
    }

    // MARK: Merge (TL §3.7)

    static func merge(_ reports: [ScanReport]) -> ScanReport {
        var entries: [String: ScanEntry] = [:]
        var order: [String] = []
        for report in reports {
            for entry in report.entries {
                let k = key(entry.symbol.namespace.path, entry.symbol.english.text) + "\u{0}" + entry.symbol.kind.rawValue
                if var existing = entries[k] {
                    existing.symbol.uses = (existing.symbol.uses + entry.symbol.uses).sorted()
                    existing.symbol.contexts.formUnion(entry.symbol.contexts)
                    entries[k] = existing
                } else {
                    entries[k] = entry
                    order.append(k)
                }
            }
        }
        return ScanReport(
            label: reports.map(\.label).joined(separator: ", "), precision: reports.first?.precision ?? .index,
            entries: sortedEntries(order.compactMap { entries[$0] }))
    }
}

enum ScanFormatter {
    static func groups(_ report: ScanReport) -> [(label: String, entries: [ScanEntry])] {
        var result: [(label: String, entries: [ScanEntry])] = []
        for entry in report.entries {
            let label = ScanReport.groupLabel(of: entry.symbol)
            if let last = result.last, BibliotekRules.sameScalars(last.label, label) {
                result[result.count - 1].entries.append(entry)
            } else {
                result.append((label, [entry]))
            }
        }
        return result
    }

    static func counts(_ entries: [ScanEntry]) -> (covered: Int, untranslated: Int) {
        let covered = entries.filter { $0.status == .covered }.count
        return (covered, entries.count - covered)
    }

    static func table(_ report: ScanReport) -> String {
        let total = counts(report.entries)
        var lines = [
            "gikh scan: \(report.label): \(report.entries.count) symbols, \(total.covered) covered, "
                + "\(total.untranslated) untranslated (resolution: \(report.precision.rawValue))"
        ]
        let cells = report.entries.map { entry in
            [
                entry.status.rawValue, entry.symbol.namespace.path, entry.symbol.english.text, entry.symbol.kind.rawValue,
                String(entry.symbol.uses.count), entry.note,
            ]
        }
        let rows = ToolingText.table(cells, padded: 5)
        var index = 0
        for group in groups(report) {
            let c = counts(group.entries)
            lines.append("")
            lines.append("\(group.label): \(c.covered) covered, \(c.untranslated) untranslated")
            for _ in group.entries {
                lines.append(rows[index])
                index += 1
            }
        }
        return lines.joined(separator: "\n") + "\n"
    }

    static func itemText(_ namespace: String, _ signature: String, senses: [String: String] = [:]) -> String {
        var text = "- {namespace: \(namespace), english: \"\(signature)\""
        if !senses.isEmpty {
            let pairs = senses.keys.sorted(by: BibliotekRules.scalarLess).map { "\($0): \(senses[$0]!)" }
            text += ", senses: {" + pairs.joined(separator: ", ") + "}"
        }
        return text + "}"
    }

    static func yaml(_ report: ScanReport, selection: [SelectedSymbol]) -> String {
        var senses: [String: [String: String]] = [:]
        for item in selection where !item.senses.isEmpty {
            senses[ScanClassifier.key(item.namespace.path, item.english.text)] = item.senses
        }
        var lines = [
            "# GENERATED by `gikh scan`: \(report.label) (resolution: \(report.precision.rawValue)). Loads as bibliotek/selection.yaml.",
            "format: 1",
            report.entries.contains(where: \.selectable) ? "symbols:" : "symbols: []",
        ]
        var written: Set<String> = []
        for group in groups(report) {
            let c = counts(group.entries)
            lines.append("  # \(group.label): \(c.covered) covered, \(c.untranslated) untranslated")
            for entry in group.entries {
                let symbol = entry.symbol
                let detail = "\(symbol.kind.rawValue), uses: \(symbol.uses.count); \(entry.note)"
                let k = ScanClassifier.key(symbol.namespace.path, symbol.english.text)
                if entry.selectable, written.insert(k).inserted {
                    let item = itemText(symbol.namespace.path, symbol.english.text, senses: senses[k] ?? [:])
                    lines.append("  \(item)  # \(entry.status.rawValue): \(detail)")
                } else {
                    lines.append("  # \(entry.status.rawValue): \(symbol.namespace.path) \(symbol.english.text): \(detail)")
                }
            }
        }
        return lines.joined(separator: "\n") + "\n"
    }

    static func diff(_ report: ScanReport, selection: [SelectedSymbol], selectionLabel: String) -> String {
        var used: [String: (String, String)] = [:]
        for entry in report.entries where entry.selectable {
            used[ScanClassifier.key(entry.symbol.namespace.path, entry.symbol.english.text)] =
                (entry.symbol.namespace.path, entry.symbol.english.text)
        }
        var selected: [String: (String, String)] = [:]
        for item in selection {
            selected[ScanClassifier.key(item.namespace.path, item.english.text)] = (item.namespace.path, item.english.text)
        }
        let all = Set(used.keys).union(selected.keys).compactMap { used[$0] ?? selected[$0] }.sorted { a, b in
            BibliotekRules.sameScalars(a.0, b.0) ? BibliotekRules.scalarLess(a.1, b.1) : BibliotekRules.scalarLess(a.0, b.0)
        }
        var lines = ["--- \(selectionLabel)", "+++ gikh scan: \(report.label)"]
        for (namespace, signature) in all {
            let k = ScanClassifier.key(namespace, signature)
            let inScan = used[k] != nil
            let inSelection = selected[k] != nil
            if inScan && !inSelection { lines.append("+  " + itemText(namespace, signature)) }
            if inSelection && !inScan { lines.append("-  " + itemText(namespace, signature)) }
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
