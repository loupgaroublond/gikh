// W06: what A→B and B→A look names up in, and the warnings they report.
// Specification: docs/a-to-b.md (cited as AB §N). Tests: docs/w06-test-plan.md.

/// Every table the developer workflow uses (design doc, "Two workflows": A↔B uses every
/// dictionary; AB §3).
///
/// Dictionaries 2, 3 and 5 are passed as ``DictionaryEntry`` values, so tests can build them in
/// code and the CLI can fill them from `BibliotekManifest.dictionaryEntries` (W07),
/// `ProjectDictionary.load` and `MacroSelectorDictionary.load`.
public struct ABDictionaries: Sendable {
    /// Dictionary 1. Keyword tokens are converted with it in both directions.
    public var keywords: KeywordTable
    /// The words (canonical and surviving suggested entries). Names are converted word by word
    /// with ``NameConverter`` over it (AB §4.2).
    public var lexicon: Lexicon
    /// Dictionary 2, including its module entries in namespace ``BibliotekDictionary/moduleNamespace``.
    public var bibliotek: [DictionaryEntry]
    /// Dictionary 3, the project's `לעקסיקאן.yaml`.
    public var project: [DictionaryEntry]
    /// Dictionary 5: macro entries in ``MacroSelectorDictionary/macroNamespace`` and selector entries.
    public var macrosAndSelectors: [DictionaryEntry]
    /// What A→B's final `fmt` step uses (AB §4.6).
    public var spellings: SpellingTable

    public init(
        keywords: KeywordTable, lexicon: Lexicon, bibliotek: [DictionaryEntry], project: [DictionaryEntry],
        macrosAndSelectors: [DictionaryEntry], spellings: SpellingTable
    ) {
        self.keywords = keywords
        self.lexicon = lexicon
        self.bibliotek = bibliotek
        self.project = project
        self.macrosAndSelectors = macrosAndSelectors
        self.spellings = spellings
    }
}

/// Something A→B or B→A could not do exactly, at a place in its input (AB §7).
public struct ABWarning: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        // A→B
        /// A word of `name` has no lexicon entry; it stays English inside the name (W06.5).
        case untranslatedWord(word: String, name: String)
        /// A word of `name` has several senses and no dictionary entry chose one; it stays
        /// English inside the name. `senses` are the candidate Yiddish words in lexicon order.
        case ambiguousWord(word: String, name: String, senses: [String])
        /// The whole Yiddish name would be a keyword's word that is not this name's keyword
        /// (question B5); the name stays English.
        case keywordCollision(name: String, yiddish: String, keyword: String)
        /// A name inside an `#if` condition; it stays English (AB §4.3).
        case compilationCondition(name: String)
        /// Several dictionary entries match the name and give different Yiddish; `wrote` is what
        /// was written (the word conversion, or the name unchanged).
        case dictionaryDisagreement(name: String, candidates: [String], wrote: String)
        /// A bare regex literal `/…/`, rewritten as `#/…/#` (question B1; task 0042).
        case bareRegexRewritten
        /// No longer reported (D-0144 item 6: a literal `/(` in string text is Mode B's `\(`, with
        /// no rewrite). Before: string text containing a literal `/(`, rewritten with `\u{2F}`.
        case slashParenRewritten
        // B→A
        /// A Yiddish word of `name` has several English readings and neither a dictionary nor the
        /// index decided (W06.4). `candidates` are the English signatures (with namespaces) or
        /// words; `wrote` is the first, which was written.
        case ambiguousYiddish(word: String, name: String, candidates: [String], wrote: String)
        /// A Yiddish word with no lexicon entry; it stays as written.
        case untranslatedYiddish(word: String, name: String)
        /// The index store has no usable Mode C file and source map for this `.gikh` file, or they
        /// do not match its text; names are resolved by the dictionaries only (AB §6.4).
        case indexNotUsable
    }

    public var kind: Kind
    /// Where in the input: line and column in Unicode scalars, 1-based (markers count in Mode B).
    public var position: TextPosition

    public init(kind: Kind, position: TextPosition) {
        self.kind = kind
        self.position = position
    }

    /// The message, exactly as AB §7 gives it (no file, no position, no line end).
    public var message: String {
        switch kind {
        case .untranslatedWord(let word, let name):
            return "no lexicon word for \"\(word)\"; it stays English in \"\(name)\""
        case .ambiguousWord(let word, let name, let senses):
            return "\"\(word)\" has several senses (\(senses.joined(separator: ", "))) and no dictionary entry "
                + "chooses one; it stays English in \"\(name)\""
        case .keywordCollision(let name, let yiddish, let keyword):
            return "\"\(name)\" would be written \"\(yiddish)\", the word of the keyword \"\(keyword)\"; the name stays English"
        case .compilationCondition(let name):
            return "\"\(name)\" is a compilation condition; it stays English"
        case .dictionaryDisagreement(let name, let candidates, let wrote):
            return "dictionary entries give \"\(name)\" several Yiddish names (\(candidates.joined(separator: ", "))); "
                + "wrote \"\(wrote)\""
        case .bareRegexRewritten:
            return "bare regex literal written as #/…/# (Mode B has no bare regex literal)"
        case .slashParenRewritten:
            return #""/(" in string text written with \u{2F} (Mode B reads "/(" as interpolation)"#
        case .ambiguousYiddish(let word, let name, let candidates, let wrote):
            return "\"\(word)\" in \"\(name)\" could be \(candidates.joined(separator: ", ")); wrote \"\(wrote)\""
        case .untranslatedYiddish(let word, let name):
            return "no English for \"\(word)\"; it stays as written in \"\(name)\""
        case .indexNotUsable:
            return "the index has no up-to-date Mode C for this file; names are resolved by the dictionaries only"
        }
    }

    /// `<file>:<line>:<column>: warning: <message>`.
    public func line(file: String) -> String {
        "\(file):\(position.line):\(position.column): warning: \(message)"
    }
}

/// Why A→B or B→A produced nothing.
public enum ABError: Error, Hashable, Sendable {
    /// B→A: the Mode B lexer's error (also what `fmt` reports).
    case modeB(ModeBError)
    /// A→B: the Mode A text cannot be put into Mode B by the slash flip (an operator that would
    /// form a comment delimiter, an unterminated literal).
    case slashes(ModeBError)
    /// A→B: swift-syntax found a syntax error in the Mode A text; `position` is its place.
    case modeASyntax(message: String, position: TextPosition)
}

/// The kinds of input `gikh to-english`, `to-yiddish` and `to-hybrid` accept (design doc,
/// "Tooling": any mode to any mode; AB §8.1).
public enum SourceMode: String, Hashable, Sendable {
    case modeA, modeB, modeC

    /// `.gikh` → Mode B. A `.swift` file whose first line starts with `#sourceLocation(file: "`
    /// and that has a `SourceMap.fileName(forSwiftFile:)` file next to it → Mode C. Any other
    /// `.swift` file → Mode A. Anything else → nil.
    public static func detect(path: String, text: String, mapExists: Bool) -> SourceMode? {
        if path.hasSuffix(".gikh") { return .modeB }
        guard path.hasSuffix(".swift") else { return nil }
        return mapExists && text.hasPrefix(modeCHeaderPrefix) ? .modeC : .modeA
    }

    /// How B→C's first line starts (`BToC.sourceLocationDirective`).
    static let modeCHeaderPrefix = "#sourceLocation(file: \""
}
