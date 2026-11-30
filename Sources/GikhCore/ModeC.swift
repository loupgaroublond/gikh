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

    public init(
        keywords: KeywordTable, fallbacks: FallbackTable, bibliotek: BibliotekManifest? = nil,
        macros: [MacroSelectorDictionary.Entry] = [], variadics: [DictionaryEntry] = []
    ) {
        self.keywords = keywords
        self.fallbacks = fallbacks
        self.bibliotek = bibliotek
        self.macros = macros
        self.variadics = variadics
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

    public init(text: String, sourceMap: SourceMap) {
        self.text = text
        self.sourceMap = sourceMap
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
