// W02 skeleton: strict name maps per namespace and per declaration signature (W02.6), and
// dictionary 3 (the per-project לעקסיקאן.yaml).
// Specification: docs/lexicon-format.md ("Dictionaries as data", "Project dictionary").

/// The scope in which a name is looked up, written as text.
///
/// - `#keyword`: Swift keywords (dictionary 1). Use ``Namespace/keywords``.
/// - otherwise a dotted path of English names: a module (`Foundation`) for its top-level
///   declarations, or a type (`Foundation.URLSession`) for its members. Valid text is one or
///   more components separated by `.`, each non-empty and made of ASCII letters, digits and
///   `_`, not starting with a digit.
///
/// Two namespaces are the same when their `path` strings are equal. The initializer does not
/// validate; ``ProjectDictionary/load(_:)`` does.
public struct Namespace: Hashable, Sendable, CustomStringConvertible {
    public var path: String

    public init(_ path: String) {
        self.path = path
    }

    /// The namespace of dictionary 1.
    public static let keywords = Namespace("#keyword")

    public var description: String { path }
}

/// A declaration name with its argument labels, e.g. `data(from:)` ↔ `דאטן(פון:)`.
///
/// - `argumentLabels == nil`: a plain name (type, property, case, keyword): `data`, `דאטן`.
/// - `argumentLabels == []`: a call with no arguments: `reload()`.
/// - otherwise one label per argument, `_` for an unlabeled one: `insert(_:at:)`.
///
/// `baseName` may be empty only when `argumentLabels` is non-nil: this is how the design doc
/// writes an initializer on the Yiddish side (`init(of:)` ↔ `(פון:)`). The English side of an
/// initializer is written `init(...)` and has base name `init`.
public struct Signature: Hashable, Sendable, CustomStringConvertible {
    public var baseName: String
    public var argumentLabels: [String]?

    public init(baseName: String, argumentLabels: [String]?) {
        self.baseName = baseName
        self.argumentLabels = argumentLabels
    }

    /// Parses `base`, `base()`, `base(l1:l2:)`, or `(l1:)`.
    ///
    /// Grammar: `text := base [ "(" { label ":" } ")" ]`, with no whitespace anywhere. `base`
    /// and each `label` are non-empty runs of scalars other than `(`, `)`, `:`, `.`, `,` and
    /// whitespace; `base` may be empty only if the parenthesized part is present. Anything else
    /// throws ``GikhError/invalidSignature(text:location:)`` with `location: nil`.
    public init(parsing text: String) throws(GikhError) {
        guard let parsed = SignatureGrammar.parse(text) else {
            throw .invalidSignature(text: text, location: nil)
        }
        self = parsed
    }

    /// The text form, the inverse of ``init(parsing:)``.
    public var text: String {
        guard let argumentLabels else { return baseName }
        return baseName + "(" + argumentLabels.map { $0 + ":" }.joined() + ")"
    }

    public var description: String { text }
}

/// The dictionaries whose Yiddish words must be in the lexicon (design doc, "Dictionaries").
public enum DictionaryKind: Int, Hashable, Sendable, CaseIterable {
    case keywords = 1
    case bibliotek = 2
    case project = 3
    case macrosAndSelectors = 5
}

/// One mapping in a dictionary: an English declaration and its Yiddish name, in a namespace.
/// Dictionaries 2 and 5, when they exist, produce values of this type.
public struct DictionaryEntry: Hashable, Sendable {
    public var dictionary: DictionaryKind
    public var namespace: Namespace
    public var english: Signature
    public var yiddish: Signature
    /// Where the entry was read from, if anywhere.
    public var location: SourceLocation?

    public init(
        dictionary: DictionaryKind, namespace: Namespace, english: Signature, yiddish: Signature,
        location: SourceLocation?
    ) {
        self.dictionary = dictionary
        self.namespace = namespace
        self.english = english
        self.yiddish = yiddish
        self.location = location
    }
}

/// The merged, strict map of dictionaries 1, 2, 3 and 5 (W02.6).
public struct NameMap: Sendable {

    private struct NameKey: Hashable, Sendable {
        var namespace: Namespace
        var signature: Signature
    }

    private let storedEntries: [DictionaryEntry]
    private let byYiddish: [NameKey: DictionaryEntry]
    private let byEnglish: [NameKey: DictionaryEntry]

    /// Builds the map, checking entries in the order given. For each entry:
    /// 1. if its two signatures differ in shape (one has `argumentLabels` and the other not, or
    ///    the label counts differ), throws ``GikhError/signatureShapeMismatch(_:)``;
    /// 2. if an earlier entry has the same `namespace` and an equal `yiddish` signature, throws
    ///    ``GikhError/duplicateYiddishName(namespace:first:second:)`` (earlier entry first);
    /// 3. if an earlier entry has the same `namespace` and an equal `english` signature, throws
    ///    ``GikhError/duplicateEnglishName(namespace:first:second:)``.
    ///
    /// Identical entries are duplicates too: nothing is ever deduplicated silently. The same
    /// signature in different namespaces is fine. Signature equality is field-wise `String`
    /// equality (so two spellings that are canonically equivalent count as equal).
    public init(entries: [DictionaryEntry]) throws(GikhError) {
        var byYiddish: [NameKey: DictionaryEntry] = [:]
        var byEnglish: [NameKey: DictionaryEntry] = [:]
        for entry in entries {
            let shapesMatch: Bool
            switch (entry.english.argumentLabels, entry.yiddish.argumentLabels) {
            case (nil, nil): shapesMatch = true
            case let (english?, yiddish?): shapesMatch = english.count == yiddish.count
            default: shapesMatch = false
            }
            guard shapesMatch else { throw .signatureShapeMismatch(entry) }
            let yiddishKey = NameKey(namespace: entry.namespace, signature: entry.yiddish)
            if let first = byYiddish[yiddishKey] {
                throw .duplicateYiddishName(namespace: entry.namespace, first: first, second: entry)
            }
            let englishKey = NameKey(namespace: entry.namespace, signature: entry.english)
            if let first = byEnglish[englishKey] {
                throw .duplicateEnglishName(namespace: entry.namespace, first: first, second: entry)
            }
            byYiddish[yiddishKey] = entry
            byEnglish[englishKey] = entry
        }
        self.storedEntries = entries
        self.byYiddish = byYiddish
        self.byEnglish = byEnglish
    }

    /// The entries, in the order given to ``init(entries:)``.
    public var entries: [DictionaryEntry] {
        storedEntries
    }

    /// The Yiddish signature mapped to `english` in `namespace`, or nil.
    public func yiddish(for english: Signature, in namespace: Namespace) -> Signature? {
        byEnglish[NameKey(namespace: namespace, signature: english)]?.yiddish
    }

    /// The English signature mapped to `yiddish` in `namespace`, or nil.
    public func english(for yiddish: Signature, in namespace: Namespace) -> Signature? {
        byYiddish[NameKey(namespace: namespace, signature: yiddish)]?.english
    }
}

/// Dictionary 3: the project identifiers in `לעקסיקאן.yaml` at a project's root.
public enum ProjectDictionary {

    /// The file name, exactly: U+05DC U+05E2 U+05E7 U+05E1 U+05D9 U+05E7 U+05D0 U+05DF `.yaml`.
    public static let fileName = "\u{05DC}\u{05E2}\u{05E7}\u{05E1}\u{05D9}\u{05E7}\u{05D0}\u{05DF}.yaml"

    /// Loads and validates a project dictionary (docs/lexicon-format.md, "Project dictionary")
    /// and builds its ``NameMap``. Every entry gets `dictionary: .project` and the location of
    /// its `-` line. Throws the first error: file-level and per-entry rules in document order,
    /// then the ``NameMap/init(entries:)`` rules.
    public static func load(_ source: SourceText) throws(GikhError) -> NameMap {
        try NameMap(entries: ProjectDictionaryLoader.entries(source))
    }
}
