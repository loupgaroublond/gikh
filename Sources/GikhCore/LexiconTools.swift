// W08 skeleton: `gikh lexicon --add`, `--scan` and `--suggest` (W08.2), and dictionary 4.
// Specification: docs/tooling.md §5 (cited as TL §N). Test plan: docs/w08-test-plan.md.

import Foundation

// MARK: - Minimal textual appends (TL §5.1)

/// Appends YAML list items to a hand-reviewed file without re-serializing it: every existing
/// byte is kept; only the list's last line may change (`key: []` → `key:`), and text is added at
/// the end.
public enum YAMLAppend {
    public enum Problem: Error, Hashable, Sendable {
        /// The list key is not the last top-level key of the file, or is neither `key:` nor
        /// `key: []` (a flow list with items, a comment after it on the same line, …).
        case listNotLast(key: String)
    }

    /// `text` with `items` appended to the top-level block list `key` (TL §5.1). Each item is the
    /// complete text of one item, starting `  - ` and ending in `\n`. An item is preceded by an
    /// empty line unless it becomes the first item of the list. If `text` does not end in `\n`,
    /// one is added first.
    public static func appending(items: [String], toList key: String, in text: String) throws(Problem) -> String {
        try LexiconEditing.append(items: items, toList: key, in: text)
    }

    /// A YAML double-quoted scalar: `"` + text with `\` → `\\` and `"` → `\"` + `"`.
    public static func quoted(_ text: String) -> String {
        var out = String.UnicodeScalarView()
        out.append("\"")
        for scalar in text.unicodeScalars {
            if scalar == "\\" || scalar == "\"" { out.append("\\") }
            out.append(scalar)
        }
        out.append("\"")
        return String(out)
    }
}

// MARK: - lexicon --add (TL §5.2)

/// `gikh lexicon --add <english> <yiddish>`: one name for the project dictionary.
public struct ProjectNameAddition: Hashable, Sendable {
    /// From `<english>`: everything before the last `.` outside parentheses.
    public var namespace: Namespace
    public var english: Signature
    public var yiddish: Signature
    public var note: String?

    public init(namespace: Namespace, english: Signature, yiddish: Signature, note: String?) {
        self.namespace = namespace
        self.english = english
        self.yiddish = yiddish
        self.note = note
    }

    /// Splits a qualified English name `ReiseApp.TripStore.add(trip:)` into namespace and
    /// signature and parses the Yiddish signature (normalized first, ``Orthography/normalize(_:)``).
    /// Rejects with ``LexiconAddRejection/invalid(message:)`` (TL §5.2.2, messages 1–3).
    public static func parse(english: String, yiddish: String, note: String?) throws(LexiconAddRejection) -> ProjectNameAddition {
        try LexiconEditing.parseAddition(english: english, yiddish: yiddish, note: note)
    }

    /// The item text appended to `לעקסיקאן.yaml` (TL §5.2.1).
    public var itemText: String {
        var text = "  - namespace: \(namespace.path)\n    english: \(YAMLAppend.quoted(english.text))\n"
            + "    yiddish: \(YAMLAppend.quoted(yiddish.text))\n"
        if let note { text += "    note: \(YAMLAppend.quoted(note))\n" }
        return text
    }
}

/// Why `--add` refused (TL §5.2.2). ``message`` is the exact text after `gikh: lexicon --add: `.
public enum LexiconAddRejection: Error, Hashable, Sendable {
    case invalid(message: String)
    /// Yiddish words of the new name that are in neither canonical nor suggested.
    case missingWords(yiddish: Signature, words: [String])
    /// The new entry collides with an earlier one (the NameMap error).
    case collision(GikhError)
    /// The dictionaries collide before anything is added.
    case existingCollision(GikhError)
    /// The project file cannot be appended to.
    case cannotAppend(file: String, key: String)
    /// The project file does not load before the addition.
    case projectFileInvalid(GikhError)

    /// The exact message (TL §5.2.2).
    public var message: String {
        LexiconEditing.message(self)
    }
}

public enum ProjectDictionaryEditor {
    /// Adds `addition` to the project dictionary `existing` (nil: the file does not exist yet)
    /// and returns the new file text (TL §5.2.1). Checks, in order: the existing file loads;
    /// every Yiddish word is in `lexicon` (``Lexicon/containsWord(_:)``); `otherDictionaries`
    /// (1, 2, 5, in that order) + the existing names + the new name go through
    /// ``NameMap/init(entries:)``; the appended text loads again with one more entry.
    ///
    /// `fileLabel` is the label used in locations (`לעקסיקאן.yaml`).
    public static func add(
        _ addition: ProjectNameAddition, existing: SourceText?, fileLabel: String, lexicon: Lexicon,
        otherDictionaries: [DictionaryEntry]
    ) throws(LexiconAddRejection) -> String {
        try LexiconEditing.add(
            addition, existing: existing, fileLabel: fileLabel, lexicon: lexicon, otherDictionaries: otherDictionaries)
    }

    /// D-0072 item 1, D-0077 item 2, D-0083 item 3: refuses
    /// ``LexiconAddRejection/invalid(message:)`` exactly where A→B does not write the name
    /// (`AToBConverter`, step 4), so the entry could never take effect:
    ///
    /// - the base name of the Yiddish signature, as `fmt` writes it in official spelling
    ///   (`spellings`), is the word of a row of `keywords`, unless that row's English is the
    ///   English base name itself (`get()` = `קריגן()`: A→B writes a name that is the keyword in
    ///   English with the keyword's word);
    /// - with `canFollowPound` (the name is a project macro's, which Mode B writes directly
    ///   after `#`, D-0049): `#` + that base name is the text of a `#` row of `keywords`, unless
    ///   the row's English is `#` + the English base name.
    ///
    /// Argument labels are not checked: a label may be a keyword's word (`in:`, `for:`). A
    /// compound name that only contains a keyword's word is accepted, since A→B compares whole
    /// names.
    public static func refuseKeywordWord(
        _ addition: ProjectNameAddition, spellings: SpellingTable, keywords: KeywordTable,
        canFollowPound: Bool = false
    ) throws(LexiconAddRejection) {
        let spelling = ABSpelling(spellings: spellings, keywords: keywords)
        let english = addition.english.baseName
        let yiddish = addition.yiddish.baseName
        // A→B leaves a name it does not translate alone, whatever it reads as.
        if HebrewText.sameScalars(yiddish, english) { return }
        if let keyword = spelling.keyword(readingName: yiddish), keyword.english != english {
            throw .invalid(
                message: "\(addition.english.text) = \(addition.yiddish.text): Mode B reads \(yiddish) as "
                    + "the keyword `\(keyword.english)` (its word \(keyword.yiddish)), so A→B never writes it as a name "
                    + "(D-0072)")
        }
        if canFollowPound, let keyword = spelling.keyword(readingName: yiddish, afterPound: true),
            keyword.english != "#" + english
        {
            throw .invalid(
                message: "\(addition.english.text) = \(addition.yiddish.text): \(english) is a macro of the project, and "
                    + "after `#` Mode B reads \(yiddish) as the keyword `\(keyword.english)` (its text \(keyword.yiddish)), "
                    + "so A→B never writes it as the macro's name (D-0083)")
        }
    }

    /// True if the project's sources declare a file-scope macro that `addition` names (D-0090
    /// item 3), which is where A→B writes the name directly after `#`:
    ///
    /// - `addition`'s namespace has one component (a macro is declared at file scope only), and
    /// - a Mode A source (`modeA`, Swift texts) declares `macro <the English base name>` at file
    ///   scope (also inside `#if` there), or a Mode B source (`modeB`, `.gikh` texts) has, outside
    ///   every bracket, the keyword `macro` followed by the English base name or by the Yiddish
    ///   base name (compared in official spelling).
    ///
    /// A Mode B text that does not lex declares nothing here. A macro that a Mode B source
    /// already names with other Yiddish words is not recognized from that source.
    public static func namesProjectMacro(
        _ addition: ProjectNameAddition, modeA: [String], modeB: [String], spellings: SpellingTable,
        keywords: KeywordTable
    ) -> Bool {
        LexiconEditing.namesProjectMacro(addition, modeA: modeA, modeB: modeB, spellings: spellings, keywords: keywords)
    }
}

// MARK: - lexicon --scan (TL §5.3)

/// A word in the code of a `.gikh` file that contains a Latin letter.
public struct UntranslatedName: Hashable, Sendable {
    /// The file as it is printed (`src/sub/b.gikh`).
    public var file: String
    /// 1-based line and column, columns in Unicode scalars (``TextPosition``).
    public var line: Int
    public var column: Int
    /// The token text as written (`fileURLWithPath`, `foo־זיצונג`).
    public var name: String

    public init(file: String, line: Int, column: Int, name: String) {
        self.file = file
        self.line = line
        self.column = column
        self.name = name
    }

    /// `<file>:<line>:<column>: <name>`.
    public var text: String {
        "\(file):\(line):\(column): \(name)"
    }
}

public enum UntranslatedNameScanner {
    /// Every `word` and `poundKeyword` token of `text` (lexed with ``ModeBLexer``) that contains a
    /// Latin letter (TL §5.3), in text order. String text, comments and regex literals are never
    /// looked at.
    public static func scan(_ text: String, file: String, keywords: KeywordTable) throws(ModeBError) -> [UntranslatedName] {
        let lexed = try ModeBLexer(keywords: keywords).lex(text)
        return lexed.tokens.compactMap { token in
            guard token.kind == .word || token.kind == .poundKeyword,
                token.text.unicodeScalars.contains(where: isLatinLetter)
            else { return nil }
            return UntranslatedName(
                file: file, line: token.range.start.line, column: token.range.start.column, name: token.text)
        }
    }

    /// True for an ASCII letter and for any letter of the Latin Unicode blocks (the W02.12 rule,
    /// docs/lexicon-format.md §8).
    public static func isLatinLetter(_ scalar: Unicode.Scalar) -> Bool {
        ProjectDictionaryLoader.isLatinLetter(scalar)
    }

    /// The summary line (TL §5.3): `<n> untranslated names (<d> distinct) in <k> of <m> files`.
    public static func summary(_ names: [UntranslatedName], fileCount: Int) -> String {
        var distinct: Set<[Unicode.Scalar]> = []
        var files: Set<[Unicode.Scalar]> = []
        for name in names {
            distinct.insert(Array(name.name.unicodeScalars))
            files.insert(Array(name.file.unicodeScalars))
        }
        return "\(names.count) untranslated names (\(distinct.count) distinct) in \(files.count) of \(fileCount) files"
    }
}

// MARK: - Dictionary 4 and lexicon --suggest (TL §5.4)

/// One proposal of dictionary 4 for an English word.
public struct CommonWordProposal: Hashable, Sendable {
    public var yiddish: String
    public var note: String
    public var origin: Origin
    public var register: String
    public var etymology: String

    public init(yiddish: String, note: String, origin: Origin, register: String, etymology: String) {
        self.yiddish = yiddish
        self.note = note
        self.origin = origin
        self.register = register
        self.etymology = etymology
    }
}

/// Dictionary 4, the common-words list `lexicon/common-words.yaml` (TL §5.4.1). Bundled
/// reference data; never loaded by the transpiler.
public struct CommonWords: Hashable, Sendable {
    /// Per English word, its proposals in file order.
    public var proposals: [String: [CommonWordProposal]]

    public init(proposals: [String: [CommonWordProposal]]) {
        self.proposals = proposals
    }

    /// Loads and validates the file (TL §5.4.1); errors are ``GikhError`` values as for the
    /// lexicon files.
    public static func load(_ source: SourceText) throws(GikhError) -> CommonWords {
        try LexiconEditing.loadCommonWords(source)
    }
}

/// What `--suggest` decided for one English word.
public enum SuggestionOutcome: Hashable, Sendable {
    /// Appended: the suggested entry's Yiddish and the number of candidate entries appended.
    case suggested(english: String, yiddish: String, candidates: Int)
    /// The lexicon already has an entry for the word.
    case known(english: String)
    /// Dictionary 4 has no proposal.
    case noProposal(english: String)

    /// The output line (TL §5.4.3).
    public var line: String {
        switch self {
        case .suggested(let english, let yiddish, let candidates):
            return "suggested: \(english) = \(yiddish) (candidates: \(candidates))"
        case .known(let english): return "known: \(english)"
        case .noProposal(let english): return "no proposal: \(english)"
        }
    }
}

/// The result of `--suggest`: new texts for the two files it may write, and the outcomes.
/// There is no field for canonical: `--suggest` never produces canonical text (TL §5.4.4).
public struct SuggestionPlan: Hashable, Sendable {
    /// Words in Unicode-scalar order.
    public var outcomes: [SuggestionOutcome]
    /// nil when nothing is appended to that file.
    public var suggestedText: String?
    public var candidatesText: String?

    public init(outcomes: [SuggestionOutcome], suggestedText: String?, candidatesText: String?) {
        self.outcomes = outcomes
        self.suggestedText = suggestedText
        self.candidatesText = candidatesText
    }

    /// The summary line: `<s> suggested, <c> candidates, <k> known, <n> without a proposal`.
    public var summary: String {
        var suggested = 0, candidates = 0, known = 0, none = 0
        for outcome in outcomes {
            switch outcome {
            case .suggested(_, _, let count):
                suggested += 1
                candidates += count
            case .known: known += 1
            case .noProposal: none += 1
            }
        }
        return "\(suggested) suggested, \(candidates) candidates, \(known) known, \(none) without a proposal"
    }
}

public enum LexiconSuggester {
    /// Plans `--suggest` for `words` (TL §5.4.2): reads the three tier texts, appends to
    /// suggested and candidates only, and loads the result with ``Lexicon/load(canonical:suggested:candidates:)``
    /// (canonical unchanged) to check it, rejecting a plan that fails to load or adds a tier
    /// conflict.
    public static func plan(
        words: [String], canonical: SourceText, suggested: SourceText, candidates: SourceText,
        commonWords: CommonWords
    ) throws(GikhError) -> SuggestionPlan {
        try LexiconEditing.plan(
            words: words, canonical: canonical, suggested: suggested, candidates: candidates, commonWords: commonWords)
    }
}
