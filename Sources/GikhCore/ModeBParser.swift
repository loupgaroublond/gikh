// W03 skeleton: parsing Mode B with swift-syntax and the syntactic role of every name (design doc,
// "Parsing", steps 2 and 3). Specification: docs/mode-b-lexer.md ("Parsing and roles").
//
// swift-syntax stays out of the public API: the implementation imports SwiftSyntax, SwiftParser
// and SwiftParserDiagnostics (swift-syntax 604.0.0, pinned exactly), and returns these types.

/// The syntactic role of a name occurrence. Roles are decided from the syntax tree alone: a type
/// name used in expression position (`״דאטן()`) is a `value`.
public enum NameRole: String, Hashable, Sendable, CaseIterable {
    /// A name that declares a type (struct, class, enum, protocol, actor, typealias,
    /// associatedtype, generic parameter, primary associated type) or appears in type position.
    case type
    /// A name that declares or refers to a value in expression position: variables, constants,
    /// functions, enum cases (declared), parameters' local names, closure parameters, accessor
    /// parameters, and every bare reference not after a `.`.
    case value
    /// An argument label: in a call (`f(צו: 1)`), a function reference (`f(צו:)`), a function,
    /// initializer, subscript or macro parameter's first name, an enum case parameter's first
    /// name, a multiple-trailing-closure label.
    case argumentLabel
    /// A label of a tuple element: in a tuple expression, tuple type or tuple pattern.
    case tupleLabel
    /// A name after `.`: member access (`א.ב`, `.ב`, `?.ב`) and key path components.
    case member
    /// The name of an attribute, property wrapper or attached macro (`@״צושטאנד`).
    case attribute
    /// A module name in an `import` declaration.
    case module
    /// The name of a freestanding macro (`#name(…)`) or a macro declaration.
    case macro
    /// A name inside the condition of `#if` / `#elseif`.
    case compilationCondition
    /// Any other name (statement labels, precedence groups, `@available` arguments, …).
    case other
}

/// Whether an occurrence introduces the name or uses it.
public enum NameOccurrence: String, Hashable, Sendable {
    case declaration
    case reference
}

/// One name occurrence: a token that swift-syntax parsed as an identifier (`identifier` or
/// `dollarIdentifier` token kind), or a label inside a compound name (`ב(אין:פֿאַר:)`), which is a
/// name whatever the word is: swift-syntax keeps a reserved word there as a `keyword` token
/// (docs/mode-b-lexer.md §8.3; task 0197).
public struct NameUse: Hashable, Sendable {
    /// The Mode B text of the token (Yiddish, or Latin if untranslated; backticks included).
    public var text: String
    /// Where it is in the Mode B source.
    public var range: TextRange
    public var role: NameRole
    public var occurrence: NameOccurrence
    /// Set when the lexer converted this word because it is a keyword table key (a contextual
    /// keyword, or a keyword after `.` or as a label, used as a name; a reserved word as a label
    /// inside a compound name is such a name too): the English spelling.
    public var keywordSpelling: String?

    public init(
        text: String, range: TextRange, role: NameRole, occurrence: NameOccurrence,
        keywordSpelling: String?
    ) {
        self.text = text
        self.range = range
        self.role = role
        self.occurrence = occurrence
        self.keywordSpelling = keywordSpelling
    }
}

/// A lexer token that was converted to an English keyword spelling and that swift-syntax used as
/// a keyword (not as a name). Every `.poundKeyword` token is one.
public struct KeywordUse: Hashable, Sendable {
    /// The Mode B text (Yiddish).
    public var text: String
    public var range: TextRange
    /// The English spelling written to the parse text.
    public var english: String

    public init(text: String, range: TextRange, english: String) {
        self.text = text
        self.range = range
        self.english = english
    }
}

/// A syntax error found by swift-syntax, placed in the Mode B source.
public struct ParseDiagnostic: Hashable, Sendable {
    /// swift-syntax's message. Not asserted by tests beyond being non-empty.
    public var message: String
    /// The start of the Mode B token whose parse-text output contains the diagnostic's position;
    /// if that position is at the end of the parse text, the end of the source.
    public var position: TextPosition

    public init(message: String, position: TextPosition) {
        self.message = message
        self.position = position
    }
}

/// A Mode B text, lexed and parsed.
public struct ParsedModeB: Sendable {
    public let lexed: LexedModeB
    /// Every error swift-syntax reports for `lexed.output`, in source order. Empty means the text
    /// parses.
    public let diagnostics: [ParseDiagnostic]
    /// Every name occurrence, in source order. Computed even when there are diagnostics.
    public let names: [NameUse]
    /// Every converted token used as a keyword, in source order. Together with the `names` whose
    /// `keywordSpelling` is set, these are exactly the tokens with a `keywordSpelling`.
    public let keywords: [KeywordUse]

    public init(lexed: LexedModeB, diagnostics: [ParseDiagnostic], names: [NameUse], keywords: [KeywordUse]) {
        self.lexed = lexed
        self.diagnostics = diagnostics
        self.names = names
        self.keywords = keywords
    }
}

public enum ModeBParser {

    /// Lexes `text` with ``ModeBLexer`` (throwing its errors), parses the parse text with
    /// swift-syntax's `Parser.parse(source:)`, and classifies every identifier token by the rules
    /// in docs/mode-b-lexer.md ("Roles").
    public static func parse(_ text: String, keywords: KeywordTable) throws(ModeBError) -> ParsedModeB {
        ModeBRoles.parse(try ModeBLexer(keywords: keywords).lex(text))
    }
}
