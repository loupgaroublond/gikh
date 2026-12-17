// W04 skeleton: B→C, Mode B text to the Mode C text the Swift compiler reads (design doc, "B→C in
// stages"). Specification: docs/b-to-c.md. Test plan: docs/w04-test-plan.md.

/// Everything B→C looks names up in besides the text itself (docs/b-to-c.md, "Dictionaries at
/// this stage"). W07 adds dictionary 5 here as a new stored property with a default, so existing
/// callers keep compiling.
public struct ModeCDictionaries: Sendable {
    /// Dictionary 1. Every keyword use is written in English from this table.
    public var keywords: KeywordTable
    /// The places where Mode C must use an English name (docs/b-to-c.md, "Fallbacks").
    public var fallbacks: FallbackTable
    /// Dictionary 2, the ביבליאטעק manifest (docs/bibliotek-generator.md §16.1): which Yiddish names
    /// are framework types and members (for `#selector` and `arguments: english`). Nil: none.
    public var bibliotek: BibliotekManifest?
    /// Dictionary 5, macros and selectors (docs/bibliotek-generator.md §12.3). Empty: none.
    public var macros: [MacroSelectorDictionary.Entry]
    /// Variadic framework functions written in English (fallback class `variadic`, BG §10; task
    /// 0095, D-0071 item 5): one entry per function, Yiddish signature ↔ English signature in its
    /// namespace. The CLI computes it with ``BibliotekManifest/variadicEntries(converter:)`` from
    /// the compiled lexicon. Empty: none.
    public var variadics: [DictionaryEntry]
    /// What the per-target prepass found in all the `.gikh` files of the target (docs/b-to-c.md
    /// §4.9; W09 P7(d)). ``TargetFacts/empty``: B→C knows only the file it converts.
    public var targetFacts: TargetFacts
    /// The English readings of argument labels, for the labels of a name that stands in English
    /// in Mode B (docs/b-to-c.md §4.18; task 0204). Nil: that rule writes nothing.
    var labelReadings: LabelReadings?
    /// True when ``targetFacts`` are the facts of the whole target (computed by `to-hybrid` and
    /// `compile`, or read from a facts file); false under `--no-target-facts` and for a single
    /// file converted without facts. False: the label rule of docs/b-to-c.md §4.18 writes nothing
    /// (task 0211; D-0161 item 2).
    public var hasTargetFacts = false
    /// Where the ASCII names of SwiftData models come from (task 0214, D-0179; docs/b-to-c.md
    /// §4.19). The default gives every model name the fixed spelling.
    public var modelNaming = ModelNaming()

    public init(
        keywords: KeywordTable, fallbacks: FallbackTable, bibliotek: BibliotekManifest? = nil,
        macros: [MacroSelectorDictionary.Entry] = [], variadics: [DictionaryEntry] = [],
        targetFacts: TargetFacts = .empty
    ) {
        self.keywords = keywords
        self.fallbacks = fallbacks
        self.bibliotek = bibliotek
        self.macros = macros
        self.variadics = variadics
        self.targetFacts = targetFacts
    }
}

/// Why B→C refused a Mode B text.
public enum BToCError: Error, Hashable, Sendable {
    /// The Mode B lexer's error (docs/mode-b-lexer.md, "Errors"), unchanged.
    case modeB(ModeBError)
    /// The text uses the `#sourceLocation` keyword (in its Mode B spelling). Mode C's own
    /// directive maps every line; a second one in the source would silently break the mapping.
    /// `position` is the start of the `#` token.
    case sourceLocationDirective(position: TextPosition)
}

/// One `.gikh` file converted to Mode C.
public struct ModeCFile: Sendable {
    /// The complete Mode C file: the `#sourceLocation` line (``BToC/sourceLocationDirective(gikhPath:)``)
    /// followed by the converted text, whose lines correspond one to one to the Mode B lines.
    public let text: String
    /// One entry per Mode C token (docs/b-to-c.md, "The source map").
    public let sourceMap: SourceMap
    /// One per `fallback` entry of ``sourceMap``, in the same order (docs/b-to-c.md §4.11).
    public let fallbacks: [FallbackUse]
    /// The key-path components left in Yiddish that dictionary 2 has as a `var`: each may be the
    /// wrapper's property (docs/b-to-c.md §4.17a; task 0169). In the order of the file.
    public let keyPathWrappers: [KeyPathWrapperUse]

    public init(
        text: String, sourceMap: SourceMap, fallbacks: [FallbackUse] = [], keyPathWrappers: [KeyPathWrapperUse] = []
    ) {
        self.text = text
        self.sourceMap = sourceMap
        self.fallbacks = fallbacks
        self.keyPathWrappers = keyPathWrappers
    }
}

/// A property component of a key-path literal that B→C leaves in Yiddish although dictionary 2 has
/// a `var` of that name (docs/b-to-c.md §4.17a; task 0169). B→C has no types: it may be the
/// program's own member, or the wrapper's computed property, whose key path is another key path
/// than the original's (same value, another identity).
public struct KeyPathWrapperUse: Hashable, Sendable {
    /// The Mode B position of the component (as ``FallbackUse``).
    public var line: Int
    public var column: Int
    /// Why no English name was written: `several-originals` (dictionary 2 has more than one
    /// English name for the word and the root is not known), `tuple-label` (a tuple label of the
    /// target or a `tuple-labels:` word of dictionary 5), `own-name` (the target declares the word).
    public var reason: String
    /// The English names of dictionary 2's `var`s of that name: unique, sorted by Unicode scalars.
    public var english: [String]
    /// The component as written in Mode B.
    public var yiddish: String

    public init(line: Int, column: Int, reason: String, english: [String], yiddish: String) {
        self.line = line
        self.column = column
        self.reason = reason
        self.english = english
        self.yiddish = yiddish
    }
}

/// The report of `gikh to-hybrid … --key-path-report <file.tsv>` (docs/b-to-c.md §4.17a).
public enum KeyPathWrapperReport {

    /// One line per use, `file⟶line⟶column⟶reason⟶english⟶yiddish` + `\n`, `english` joined with
    /// `,`; no header; sorted and escaped as ``FallbackReport/render(_:)``. No uses: the empty text.
    public static func render(_ files: [(path: String, uses: [KeyPathWrapperUse])]) -> String {
        var rows: [(path: String, use: KeyPathWrapperUse)] = []
        for file in files {
            for use in file.uses { rows.append((file.path, use)) }
        }
        let sorted = rows.enumerated().sorted { a, b in
            let (x, y) = (a.element, b.element)
            if !x.path.utf8.elementsEqual(y.path.utf8) { return x.path.utf8.lexicographicallyPrecedes(y.path.utf8) }
            if x.use.line != y.use.line { return x.use.line < y.use.line }
            if x.use.column != y.use.column { return x.use.column < y.use.column }
            return a.offset < b.offset
        }
        var text = ""
        for (_, row) in sorted {
            let fields = [
                row.path, String(row.use.line), String(row.use.column), row.use.reason,
                row.use.english.joined(separator: ","), row.use.yiddish,
            ]
            text += fields.map(SourceMap.escaped).joined(separator: "\t") + "\n"
        }
        return text
    }
}

/// One English fallback token B→C wrote: one per `fallback` source-map entry, in the same order
/// (docs/b-to-c.md §4.11; W09 P12).
public struct FallbackUse: Hashable, Sendable {
    /// The Mode B position of the token (`SourceMapEntry.gikhLine`/`gikhColumn`: 1-based, the
    /// column in Unicode scalars). An inserted label (empty `gikhText`) has the position of the
    /// parameter name it was inserted before.
    public var line: Int
    public var column: Int
    /// `requirement`, `override`, `enum-case-pattern`, `variadic`, `macro`, `macro-argument`,
    /// `selector`, `attribute`, `builtin-label`, `tuple-label`, `key-path`, `untranslated` or
    /// `model-name` (a SwiftData model's ASCII name, task 0214, docs/b-to-c.md §4.19).
    public var fallbackClass: String
    /// The id of the task that tracks it; empty when no table names one.
    public var task: String
    /// The Mode C text (`SourceMapEntry.swiftText`).
    public var english: String
    /// The Mode B text (`gikhText`); for an inserted label, the Mode B parameter name it stands
    /// before.
    public var yiddish: String

    public init(line: Int, column: Int, fallbackClass: String, task: String, english: String, yiddish: String) {
        self.line = line
        self.column = column
        self.fallbackClass = fallbackClass
        self.task = task
        self.english = english
        self.yiddish = yiddish
    }
}

/// The fallback report of `gikh to-hybrid … --fallback-report <file.tsv>` (docs/b-to-c.md §4.11).
public enum FallbackReport {

    /// One line per use, `file⟶line⟶column⟶class⟶task⟶english⟶yiddish` + `\n`, no header. Rows
    /// are sorted by the file path's UTF-8 bytes, then line, then column (otherwise the order
    /// given is kept); every field is escaped as in the source map. No uses: the empty text.
    public static func render(_ files: [(path: String, fallbacks: [FallbackUse])]) -> String {
        var rows: [(path: String, use: FallbackUse)] = []
        for file in files {
            for use in file.fallbacks { rows.append((file.path, use)) }
        }
        let sorted = rows.enumerated().sorted { a, b in
            let (x, y) = (a.element, b.element)
            if !x.path.utf8.elementsEqual(y.path.utf8) { return x.path.utf8.lexicographicallyPrecedes(y.path.utf8) }
            if x.use.line != y.use.line { return x.use.line < y.use.line }
            if x.use.column != y.use.column { return x.use.column < y.use.column }
            return a.offset < b.offset
        }
        var text = ""
        for (_, row) in sorted {
            let fields = [
                row.path, String(row.use.line), String(row.use.column), row.use.fallbackClass, row.use.task,
                row.use.english, row.use.yiddish,
            ]
            text += fields.map(SourceMap.escaped).joined(separator: "\t") + "\n"
        }
        return text
    }
}

public enum BToC {

    /// The number of lines B→C writes before the converted text: the one `#sourceLocation` line.
    /// Mode B line `L` is Mode C line `L + headerLineCount`.
    public static let headerLineCount = 1

    /// `#sourceLocation(file: "<gikhPath>", line: 1)` followed by `\n`. In `gikhPath`, `\` is
    /// written `\\` and `"` is written `\"`; every other scalar as is.
    public static func sourceLocationDirective(gikhPath: String) -> String {
        var escaped = String.UnicodeScalarView()
        for scalar in gikhPath.unicodeScalars {
            if scalar == "\\" || scalar == "\"" { escaped.append("\\") }
            escaped.append(scalar)
        }
        return "#sourceLocation(file: \"" + String(escaped) + "\", line: 1)\n"
    }

    /// Converts a Mode B text to Mode C (docs/b-to-c.md, "Mode C, token by token").
    ///
    /// - `gikhPath` is written into the `#sourceLocation` directive and the source map exactly as
    ///   given (the build tools pass the absolute path of the `.gikh` file).
    /// - Lexer errors are thrown as ``BToCError/modeB(_:)``. Syntax errors found by swift-syntax are
    ///   not errors here: the text is converted anyway and the compiler reports them, mapped back.
    public static func transpile(
        _ modeB: String, gikhPath: String, dictionaries: ModeCDictionaries
    ) throws(BToCError) -> ModeCFile {
        let lexed: LexedModeB
        do {
            lexed = try ModeBLexer(keywords: dictionaries.keywords).lex(modeB)
        } catch {
            throw .modeB(error)
        }
        if let directive = lexed.tokens.first(where: {
            $0.kind == .poundKeyword && $0.keywordSpelling == "#sourceLocation"
        }) {
            throw .sourceLocationDirective(position: directive.range.start)
        }
        return ModeCWriter.write(lexed, gikhPath: gikhPath, dictionaries: dictionaries)
    }
}

/// The module names the toolchain gives Yiddish-named targets (D-0022).
public enum ModuleName {
    /// SwiftPM and Xcode replace every scalar that is not allowed in a C99 extended identifier with
    /// `_`. Of the scalars a Gikh name can contain, that is the gershayim ״ (U+05F4), the maqaf
    /// ־ (U+05BE) and the geresh ׳ (U+05F3). This function replaces exactly those three with `_`
    /// and leaves every other scalar unchanged: `״פרוב־מאדול` → `_פרוב_מאדול`.
    public static func compiled(_ name: String) -> String {
        var result = String.UnicodeScalarView()
        for scalar in name.unicodeScalars {
            switch scalar.value {
            case 0x05F4, 0x05BE, 0x05F3: result.append("_")
            default: result.append(scalar)
            }
        }
        return String(result)
    }
}
