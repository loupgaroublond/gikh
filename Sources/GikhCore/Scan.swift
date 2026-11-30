// W08 skeleton: `gikh scan`, covered and untranslated symbols (W08.1).
// Specification: docs/tooling.md §3 (cited as TL §N). Test plan: docs/w08-test-plan.md.

import Foundation

/// Whether a used symbol has a Yiddish name in Mode B (TL §3.5.1).
public enum ScanStatus: String, Hashable, Sendable {
    case covered
    case untranslated
}

/// One line of a scan report: a resolved symbol and its status.
public struct ScanEntry: Hashable, Sendable {
    public var symbol: ResolvedSymbol
    public var status: ScanStatus
    /// `wrapped`, `no-rename-needed`, `dictionary 5`, an ``UnwrappedReason`` raw value,
    /// `not-selected`, `no-group`, `unresolved`, `not-in-dictionary-5` or `syntactic`.
    public var reason: String
    /// The manifest's fallback classes for the symbol (an entry's `fallback`, or an unwrapped
    /// symbol's class), in ``FallbackClass`` order.
    public var fallback: [FallbackClass]
    /// English lookup keys with no lexicon entry, in order of first appearance (TL §3.5.2).
    public var words: [String]
    /// True if the entry can be an item of `bibliotek/selection.yaml` (TL §3.5.4).
    public var selectable: Bool

    public init(
        symbol: ResolvedSymbol, status: ScanStatus, reason: String, fallback: [FallbackClass],
        words: [String], selectable: Bool
    ) {
        self.symbol = symbol
        self.status = status
        self.reason = reason
        self.fallback = fallback
        self.words = words
        self.selectable = selectable
    }

    /// The NOTE text (TL §3.5.3): reason, then `fallback: …`, `implements: …`, `words: …`, joined
    /// by `; `.
    public var note: String {
        var parts = [reason]
        if !fallback.isEmpty { parts.append("fallback: " + fallback.map(\.rawValue).joined(separator: ", ")) }
        if !symbol.contexts.isEmpty {
            parts.append("implements: " + symbol.contexts.sorted().map(\.rawValue).joined(separator: ", "))
        }
        if !words.isEmpty { parts.append("words: " + words.joined(separator: ", ")) }
        return parts.joined(separator: "; ")
    }
}

/// The dictionaries a scan compares with (TL §3.5.1).
public struct ScanDictionaries: Sendable {
    public var config: BibliotekConfig
    public var manifest: BibliotekManifest
    public var macros: [MacroSelectorDictionary.Entry]
    /// For the `words` of untranslated symbols; nil means no words are computed.
    public var lexicon: Lexicon?

    public init(
        config: BibliotekConfig, manifest: BibliotekManifest, macros: [MacroSelectorDictionary.Entry],
        lexicon: Lexicon?
    ) {
        self.config = config
        self.manifest = manifest
        self.macros = macros
        self.lexicon = lexicon
    }
}

/// The output formats of `gikh scan --format` (TL §3.6).
public enum ScanFormat: String, Hashable, Sendable, CaseIterable {
    case table
    case yaml
    case diff
}

/// A whole scan: every resolved symbol with its status, sorted (TL §3.5).
public struct ScanReport: Hashable, Sendable {
    /// The projects' directory names joined by `, ` (no paths).
    public var label: String
    public var precision: ResolutionPrecision
    /// Sorted by group label, namespace, signature text, kind, each by Unicode scalars.
    public var entries: [ScanEntry]

    public init(label: String, precision: ResolutionPrecision, entries: [ScanEntry]) {
        self.label = label
        self.precision = precision
        self.entries = entries
    }

    /// Classifies every symbol of `resolution` against `dictionaries` (TL §3.5.1–§3.5.2).
    public static func build(
        label: String, resolution: SymbolResolution, dictionaries: ScanDictionaries
    ) -> ScanReport {
        ScanClassifier.build(label: label, resolution: resolution, dictionaries: dictionaries)
    }

    /// The heading a symbol is grouped under: its group, else its module (no group), else `?`.
    public static func groupLabel(of symbol: ResolvedSymbol) -> String {
        if symbol.unresolved { return "?" }
        return symbol.group ?? symbol.module
    }

    /// `--format table` (TL §3.6.1), byte for byte.
    public var tableText: String {
        ScanFormatter.table(self)
    }

    /// `--format yaml` (TL §3.6.2): a valid `bibliotek/selection.yaml`, with status comments.
    public var yamlText: String {
        ScanFormatter.yaml(self, selection: [])
    }

    /// `--format yaml` with a selection (TL §3.6.2, D-0064): ``yamlText`` with the `senses` of every
    /// item of `selection` that is also an item line carried over, as `, senses: {<key>: <tag>, ...}`
    /// (flow mapping, keys sorted by scalars) after `english: "<sig>"`. With `[]` it equals
    /// ``yamlText``.
    public func yamlText(selection: [SelectedSymbol]) -> String {
        ScanFormatter.yaml(self, selection: selection)
    }

    /// `--format diff` (TL §3.6.3): the change that makes `selection` list exactly the
    /// selectable symbols of this report. `selectionLabel` is printed in the `---` line.
    public func diffText(selection: [SelectedSymbol], selectionLabel: String) -> String {
        ScanFormatter.diff(self, selection: selection, selectionLabel: selectionLabel)
    }

    /// Merges the reports of several projects (TL §3.7): uses and contexts are combined per
    /// (namespace, signature, kind); labels joined by `, ` in argument order.
    public static func merge(_ reports: [ScanReport]) -> ScanReport {
        ScanClassifier.merge(reports)
    }
}

/// The English words a `gikh scan --format yaml` text lists after `; words: ` (TL §5.3.1), in
/// order of first appearance, each once. For `gikh lexicon --suggest --from-scan`.
public enum ScanWords {
    public static func words(inScanYAML text: String) -> [String] {
        let marker = "; words: "
        var result: [String] = []
        var seen: Set<String> = []
        for line in ToolingText.split(text, on: "\n") {
            guard let range = line.range(of: marker, options: .backwards) else { continue }
            for word in line[range.upperBound...].components(separatedBy: ", ") where !word.isEmpty {
                if seen.insert(word).inserted { result.append(word) }
            }
        }
        return result
    }

    /// The missing lookup keys of `signature` (TL §3.5.2): the base name (except `init`,
    /// `subscript`) and each label other than `_`, split into words by docs/lexicon-format.md
    /// §5.1; a key with no entry in `lexicon.entries` is missing.
    public static func missingWords(of signature: Signature, lexicon: Lexicon) -> [String] {
        ScanClassifier.missingWords(of: signature, known: Set(lexicon.entries.compactMap(\.english)))
    }
}
