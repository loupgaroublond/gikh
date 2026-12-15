// W06: A→B, English Swift (Mode A) to Yiddish (Mode B, fmt form), and B→A back.
// Specification: docs/a-to-b.md (cited as AB §N). Tests: docs/w06-test-plan.md.
//
// The implementation is in AToBConverter.swift and BToAConverter.swift (swift-syntax internally,
// as ModeBRoles and CToB do); swift-syntax never appears in the public API.

/// The result of converting one Mode A file.
public struct AToBResult: Sendable {
    /// The Mode B text, in fmt form (`ModeBFormatter.format(_, spellings: dictionaries.spellings)`).
    public let text: String
    /// Every warning, in input order (AB §7.1).
    public let warnings: [ABWarning]
    /// Every English word that has no lexicon entry, once each, in order of first use (W06.5).
    public let untranslatedWords: [String]
    /// Dictionary-3 entries A→B needs and the project dictionary does not have yet: one per
    /// project declaration whose Yiddish signature does not give back its English signature by
    /// words alone (AB §5.2), in input order, `dictionary: .project`, `location: nil`.
    public let projectAdditions: [DictionaryEntry]
    /// == ModeBFormatter.format(text, spellings: dictionaries.spellings, keywords: dictionaries.keywords).keywordVariants
    /// (positions in the Mode B output, where `verify` reports them)
    public let keywordVariants: [KeywordVariant]

    /// Every name kept English because its Yiddish would be read back as a compound lexicon entry
    /// of another English name (D-0158 item 3), one per place the name stands, in input order.
    public let compoundCollisions: [CompoundNameCollision]

    public init(
        text: String, warnings: [ABWarning], untranslatedWords: [String], projectAdditions: [DictionaryEntry],
        keywordVariants: [KeywordVariant] = [], compoundCollisions: [CompoundNameCollision] = []
    ) {
        self.text = text
        self.warnings = warnings
        self.untranslatedWords = untranslatedWords
        self.projectAdditions = projectAdditions
        self.keywordVariants = keywordVariants
        self.compoundCollisions = compoundCollisions
    }
}

/// A name A→B kept English: word by word it would be written `yiddish`, which holds a compound
/// entry of the lexicon and so reads back as `readsAs`, another name (D-0158 item 3). Written in
/// Yiddish, `overTake` and `takeover` would be one name in Mode B.
public struct CompoundNameCollision: Hashable, Sendable {
    /// The English name as written in Mode A.
    public var name: String
    /// What the name would have been written as.
    public var yiddish: String
    /// What that Yiddish reads back as.
    public var readsAs: String
    /// Where in the Mode A input.
    public var position: TextPosition

    public init(name: String, yiddish: String, readsAs: String, position: TextPosition) {
        self.name = name
        self.yiddish = yiddish
        self.readsAs = readsAs
        self.position = position
    }

    public var message: String {
        "\"\(name)\" would be written \"\(yiddish)\", which holds a compound lexicon entry and reads back as \"\(readsAs)\"; the name stays English"
    }

    /// `<file>:<line>:<column>: warning: <message>`.
    public func line(file: String) -> String {
        "\(file):\(position.line):\(position.column): warning: \(message)"
    }
}

public enum AToB {

    /// Mode A → Mode B (AB §4):
    ///
    /// 1. parse with swift-syntax (a syntax error throws ``ABError/modeASyntax(message:position:)``);
    /// 2. rewrite a bare regex literal as `#/…/#`, with a warning;
    /// 3. `SlashFlip.toModeB` on the result (errors throw ``ABError/slashes(_:)``); a literal `/(`
    ///    in string text becomes `\(` there (D-0144 item 6);
    /// 4. replace each keyword token by its dictionary-1 Yiddish and each name token by its
    ///    Yiddish (AB §4.2: dictionaries 5, 2, 3 by name, then the lexicon word by word);
    /// 5. `ModeBFormatter.format(_, spellings: dictionaries.spellings)`.
    ///
    /// `module` is the project's English module name: the first component of the namespaces of
    /// the project's own declarations (dictionary 3).
    public static func transpile(
        _ modeA: String, module: String, dictionaries: ABDictionaries
    ) throws(ABError) -> AToBResult {
        try AToBConverter.transpile(modeA, module: module, dictionaries: dictionaries)
    }
}

/// The result of converting one Mode B file to Mode A.
public struct BToAResult: Sendable {
    /// The Mode A text: no markers, slashes flipped back, English keywords and names.
    public let text: String
    /// Every warning, in input order (AB §7.2).
    public let warnings: [ABWarning]
    /// step 1's keyword-aware fmt keywordVariants (positions in the Mode B input)
    public let keywordVariants: [KeywordVariant]
    /// The invisible characters step 1's fmt deleted from inside names (D-0146 item 1), with their
    /// positions in the Mode B input.
    public let removed: [RemovedMarker]

    /// The names step 1's fmt would join (D-0158 item 2), with their positions in the Mode B
    /// input. If there is one, `text` was read from a file in which two names became one: the
    /// command line writes nothing then.
    public let joinedNames: [JoinedNames]

    public init(
        text: String, warnings: [ABWarning], keywordVariants: [KeywordVariant] = [], removed: [RemovedMarker] = [],
        joinedNames: [JoinedNames] = []
    ) {
        self.text = text
        self.warnings = warnings
        self.keywordVariants = keywordVariants
        self.removed = removed
        self.joinedNames = joinedNames
    }
}

public enum BToA {

    /// Mode B → Mode A (AB §6):
    ///
    /// 1. `ModeBFormatter.format(_, spellings: dictionaries.spellings)` (normalizes code words and
    ///    rewrites recorded variants; lexer errors throw ``ABError/modeB(_:)``);
    /// 2. `ModeBParser.parse` of the result with `dictionaries.keywords`;
    /// 3. every keyword use and every other non-name token is written as its parse-text output
    ///    (English keywords, no markers, slashes flipped back);
    /// 4. every name is written in English: dictionaries 5, 2, 3 by Yiddish name, then the lexicon
    ///    word by word; a word with several English readings is settled by its signature group,
    ///    the declaration's dictionary-3 entry, or the index (AB §6.2–§6.3). What is still
    ///    ambiguous gets the first candidate and a warning.
    ///
    /// `gikhPath` must be the path B→C wrote into the `.gikhmap` of this file (the absolute path
    /// of the `.gikh` file in a build); it selects the file's occurrences in `index`. With
    /// `index` nil, or when the index has no matching Mode C file for `gikhPath`, B→A is best
    /// effort (design doc: "best effort, with a warning at every ambiguous spot").
    public static func transpile(
        _ modeB: String, gikhPath: String, module: String, dictionaries: ABDictionaries, index: CompilerIndex?
    ) throws(ABError) -> BToAResult {
        try BToAConverter.transpile(modeB, gikhPath: gikhPath, module: module, dictionaries: dictionaries, index: index)
    }
}
