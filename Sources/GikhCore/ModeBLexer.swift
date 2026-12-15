// W03 skeleton: the Mode B lexer (design doc, "Parsing", step 1) and the slash flip.
// Specification: docs/mode-b-lexer.md. Test plan: docs/w03-test-plan.md.
//
// The lexer is closed and mechanical: it never decides whether a word is used as a keyword or as a
// name. It rewrites every whole word that is a keyword table key to its English spelling and lets
// swift-syntax apply Swift's own rules (ModeBParser).

/// The five invisible bidi markers of the design doc's marking rule. Everywhere else in code they
/// are errors; inside string text, comments and regex literals they are text.
public enum BidiMarker {
    /// U+200F RIGHT-TO-LEFT MARK.
    public static let rlm: Unicode.Scalar = "\u{200F}"
    /// U+2066 LEFT-TO-RIGHT ISOLATE.
    public static let lri: Unicode.Scalar = "\u{2066}"
    /// U+2067 RIGHT-TO-LEFT ISOLATE.
    public static let rli: Unicode.Scalar = "\u{2067}"
    /// U+2068 FIRST STRONG ISOLATE.
    public static let fsi: Unicode.Scalar = "\u{2068}"
    /// U+2069 POP DIRECTIONAL ISOLATE.
    public static let pdi: Unicode.Scalar = "\u{2069}"

    /// True for exactly the five scalars above.
    public static func isMarker(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x200F, 0x2066, 0x2067, 0x2068, 0x2069: return true
        default: return false
        }
    }
}

/// The kinds of token the Mode B lexer produces (docs/mode-b-lexer.md, "Tokens").
public enum ModeBTokenKind: Hashable, Sendable {
    // Code
    /// An identifier-shaped word: a name or a keyword (the lexer does not decide which). Includes
    /// `$`-words (`$0`, `$צאל`) and backticked words (`` `קלאס` ``, backticks included). If the
    /// word (inside the backticks, for a backticked word) is a key of the keyword table, its
    /// output is the English spelling and ``ModeBToken/keywordSpelling`` is set.
    case word
    /// `#` immediately followed by a word, where `#` + word is a key of the keyword table
    /// (`#אױב` → `#if`). Output is the English spelling.
    case poundKeyword
    /// A numeric literal. Output equals text.
    case number
    /// A run of operator characters. Output is the text with every `\` replaced by `/`.
    case `operator`
    /// One punctuation scalar: `( ) [ ] { } , : ; @ # . $` (`.` only when not part of an
    /// operator; `#` and `$` only when not part of another token). Output equals text.
    case punctuation
    /// A `/` in code that is not part of a comment delimiter: the key-path backslash. Output `\`.
    case keyPathSlash

    // String literals
    /// The opening delimiter: optional `#`s, then `"` or `"""`. Output equals text.
    case stringOpen
    /// Literal text between delimiters and interpolations, escapes included. Output equals text,
    /// except that `\` + the literal's `#`s + `(`, Mode B's spelling of the literal text `/#ⁿ(`
    /// (D-0144 item 6), is written `/` + the same `#`s + `(`.
    case stringText
    /// `/` + the literal's `#`s + `(`. Output: `\` + the same `#`s + `(`.
    case interpolationOpen
    /// The `)` that closes an interpolation. Output `)`.
    case interpolationClose
    /// The closing delimiter: `"` or `"""`, then the same number of `#`s. Output equals text.
    case stringClose

    /// A whole extended regex literal `#…/…/#…`, delimiters included. Output equals text.
    case regex

    // Trivia
    /// A maximal run of spaces, tabs, U+000B and U+000C. Output equals text.
    case whitespace
    /// One line end: `\n`, `\r\n` or `\r`. Output equals text.
    case newline
    /// One bidi marker scalar in code (``BidiMarker``). Output is empty.
    case marker
    /// `//` to the end of the line (the line end not included). Output equals text.
    case lineComment
    /// `/*` to the matching `*/`, nested comments included. Output equals text.
    case blockComment
}

/// One token of a Mode B text. The tokens of a text cover it exactly, in order, with no gaps.
public struct ModeBToken: Hashable, Sendable {
    public var kind: ModeBTokenKind
    /// The token's scalars exactly as in the source.
    public var text: String
    /// What the token contributes to the parse text.
    public var output: String
    /// Where `text` is in the source.
    public var range: TextRange
    /// Where `output` is in the parse text, as UTF-8 byte offsets.
    public var outputUTF8Range: Range<Int>
    /// For `.word` and `.poundKeyword` tokens whose (unbackticked) text is a keyword table key:
    /// the English spelling (`func`, `willSet`, `#if`). Otherwise nil.
    public var keywordSpelling: String?

    public init(
        kind: ModeBTokenKind, text: String, output: String, range: TextRange,
        outputUTF8Range: Range<Int>, keywordSpelling: String?
    ) {
        self.kind = kind
        self.text = text
        self.output = output
        self.range = range
        self.outputUTF8Range = outputUTF8Range
        self.keywordSpelling = keywordSpelling
    }
}

/// A lexed Mode B text.
public struct LexedModeB: Sendable {
    /// The input, unchanged.
    public let source: String
    /// The tokens. Concatenating every `text` gives `source` exactly (scalars).
    public let tokens: [ModeBToken]
    /// The parse text: the concatenation of every token's `output`. Keywords in English, no bidi
    /// markers in code, slashes unflipped; names, string text, comments and regex literals as in
    /// the source.
    public let output: String

    public init(source: String, tokens: [ModeBToken], output: String) {
        self.source = source
        self.tokens = tokens
        self.output = output
    }
}

/// Errors from the Mode B lexer and the slash flip. A separate family from ``GikhError`` (whose
/// cases are fixed by W02's locked tests). The first problem in text order is thrown.
public enum ModeBError: Error, Hashable, Sendable {
    /// A bidi marker inside a code token: removing it would join the scalars around it into one
    /// token (a word, a number, an operator, `#` + word, `/(` …). `position` is the marker's.
    case markerInsideToken(marker: Unicode.Scalar, position: TextPosition)
    /// In code (outside string text, comments and regex literals): a scalar that is
    /// Default_Ignorable_Code_Point or Bidi_Control in Unicode, other than the five markers
    /// (ZWSP, ZWJ, LRM, LRE…RLO, ALM U+061C, soft hyphen U+00AD, U+FEFF, …). Also inside words.
    case forbiddenCharacter(scalar: Unicode.Scalar, position: TextPosition)
    /// In code: a scalar that starts no token (`'`, U+00A0, a control character, …).
    case unexpectedCharacter(scalar: Unicode.Scalar, position: TextPosition)
    /// A string literal with no closing delimiter (a single-line one reached a line end).
    /// `start` is the position of its first scalar (its first `#` or `"`).
    case unterminatedString(start: TextPosition)
    /// A block comment with no matching `*/`. `start` is the position of its `/`.
    case unterminatedBlockComment(start: TextPosition)
    /// An extended regex literal with no closing delimiter. `start` is the position of its first `#`.
    case unterminatedRegex(start: TextPosition)
    /// A backtick with no closing backtick on the same line. `start` is the opening backtick.
    case unterminatedBacktick(start: TextPosition)
    /// No longer thrown (D-0144 item 6): in a Mode B string body `\` followed by the literal's `#`s
    /// and `(` is the literal text `/#ⁿ(`. The case stays for the callers that name it.
    case backslashInterpolation(position: TextPosition)
    /// No longer thrown (D-0144 item 6): the literal text `/` + the literal's `#`s + `(` of a Mode C
    /// string body is written `\#ⁿ(` in Mode B. The case stays for the callers that name it.
    case unrepresentableSlashParen(position: TextPosition)
    /// Flipping slashes in code would create or destroy a comment delimiter: an operator whose
    /// flipped text contains `//`, `/*` or `*/`, or ends in `/` right before a `/` or `*`.
    /// `position` is the operator's first scalar.
    case slashFormsComment(position: TextPosition)
}

/// The Mode B lexer: keywords to English, bidi markers out, slashes unflipped.
public struct ModeBLexer: Sendable {

    public let keywords: KeywordTable

    public init(keywords: KeywordTable) {
        self.keywords = keywords
    }

    /// Lexes `text` (docs/mode-b-lexer.md, "Lexing"). Does not normalize, does not rewrite
    /// variants and does not check orthography: a name in a non-stored form is lexed as written
    /// and does not match a keyword. Throws the first ``ModeBError`` in text order.
    public func lex(_ text: String) throws(ModeBError) -> LexedModeB {
        var core = ModeBLexerCore(text: text, mode: .lex(keywords))
        try core.run()
        return LexedModeB(source: text, tokens: core.tokens, output: String(core.output))
    }
}

/// The slash flip alone, in both directions (docs/mode-b-lexer.md, "Slashes"). Keywords and
/// markers are not touched (markers are copied like any other scalar and never validated).
public enum SlashFlip {

    /// Mode B → Mode C slashes: in code `\` → `/` and `/` → `\` (comment delimiters excepted);
    /// in string bodies `/` + n `#` + `(` → `\` + n `#` + `(` (an interpolation) and `\` + n `#` +
    /// `(` → `/` + n `#` + `(` (literal text, D-0144 item 6); string text, comments and regex
    /// literals otherwise unchanged. Throws ``ModeBError/slashFormsComment(position:)`` and the
    /// `unterminated…` errors.
    public static func toModeC(_ modeB: String) throws(ModeBError) -> String {
        var core = ModeBLexerCore(text: modeB, mode: .flip)
        try core.run()
        return String(core.output)
    }

    /// The inverse: for every `b` that ``toModeC(_:)`` accepts, `toModeB(toModeC(b))` has exactly
    /// the scalars of `b`. Input is Mode C without bare `/…/` regex literals (every code `/` that
    /// is not a comment delimiter is taken as an operator character). Throws
    /// ``ModeBError/slashFormsComment(position:)`` and the `unterminated…` errors.
    public static func toModeB(_ modeC: String) throws(ModeBError) -> String {
        var flip = ModeCSlashFlip(text: modeC)
        try flip.run()
        return String(flip.output)
    }
}
