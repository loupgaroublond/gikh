// W07 skeleton: reading interfaces and generating ביבליאטעק (W07.1, W07.4, W07.5).
// Specification: docs/bibliotek-generator.md (cited as BG §N).

/// What a declaration read from an interface is, for the dictionaries.
public enum DeclarationKind: String, Hashable, Sendable, CaseIterable {
    /// `struct`, `class`, `enum`, `protocol`, `actor`, `typealias` or `associatedtype`: wrapped
    /// as a `typealias`.
    case type
    case function = "func"
    case variable = "var"
    case initializer = "init"
    case `subscript`
    /// An enum case: wrapped as a static `var` (no payload) or a static `func` (payload).
    case enumCase = "case"
}

/// A context in which Mode C must write the English name even though a wrapper exists, or a
/// reason no wrapper can exist (BG §10). Each class is one `fallback` task (W04.2, W07.5, W11).
public enum FallbackClass: String, Hashable, Sendable, CaseIterable {
    /// A protocol requirement: the conforming declaration must use the English name
    /// (`body`, `id`, `run()`, `init(from:)`, associated types).
    case requirement
    /// A member of an `open` class: an `override` must use the English name (`loadView()`).
    case override
    /// An enum case: a `case` pattern (with or without a payload) and exhaustive `switch`
    /// need the real case name.
    case enumCasePattern = "enum-case-pattern"
    /// The declaration has a variadic parameter; Swift cannot forward one.
    case variadic
    /// A property component of a key-path literal (task 0156, D-0127): a key path cannot be
    /// inlined, so the wrapper's property is another key path than the original's and B→C writes
    /// the original's name. A class of B→C alone: no entry and no unwrapped symbol carries it.
    case keyPath = "key-path"
    /// A word of the name is missing from the lexicon (or ambiguous); not wrapped until a
    /// translator adds it.
    case untranslated
    /// The declaration uses a feature the generator does not copy (BG §7.2: an attribute
    /// outside the copy list, `@_lifetime`, `~Escapable`, …).
    case unsupported
}

/// Why a selected declaration got no wrapper (BG §7.1).
public enum UnwrappedReason: String, Hashable, Sendable, CaseIterable {
    /// Every overload is deprecated on macOS (or everywhere).
    case deprecated
    /// Every overload is unavailable on macOS.
    case unavailable
    /// The Yiddish declaration would be identical to the English one (`init()`, `init(_:)`,
    /// a subscript with only `_` labels). Covered: the original is used under its type's
    /// Yiddish name.
    case noRenameNeeded = "no-rename-needed"
    /// A word has no lexicon entry. Fallback class ``FallbackClass/untranslated``.
    case missingWords = "missing-words"
    /// A word has several lexicon entries. Fallback class ``FallbackClass/untranslated``.
    case ambiguousWords = "ambiguous-words"
    /// Fallback class ``FallbackClass/variadic``.
    case variadic
    /// Fallback class ``FallbackClass/unsupported``.
    case unsupportedFeature = "unsupported-feature"
    /// A Yiddish name of the symbol (its base or a label) would be the word of a keyword whose
    /// English is not that name's (Mode B would read it as the keyword). Fallback class
    /// ``FallbackClass/untranslated``: a lexicon decision. Added by the W07 implementation.
    case keywordWord = "keyword-word"
}

/// One public declaration read from an interface, before selection (BG §6).
public struct InterfaceDeclaration: Hashable, Sendable {
    public var kind: DeclarationKind
    /// The Swift module whose interface declares it (`SwiftUICore`).
    public var module: String
    /// Group-based namespace (BG §6.2): `SwiftUI` for a top-level declaration of SwiftUICore,
    /// `SwiftUI.View` for a member of `View` or of an extension of `View`.
    public var namespace: Namespace
    public var english: Signature
    /// Fallback contexts that apply even when it is wrapped: ``FallbackClass/requirement``,
    /// ``FallbackClass/override``, ``FallbackClass/enumCasePattern``.
    public var contexts: [FallbackClass]
    /// Set when the declaration cannot be wrapped whatever the lexicon says:
    /// `.deprecated`, `.unavailable`, `.noRenameNeeded`, `.variadic`, `.unsupportedFeature`.
    public var skip: UnwrappedReason?
    /// 1-based line of the declaration's first token (its first attribute) in the interface.
    public var line: Int

    public init(
        kind: DeclarationKind, module: String, namespace: Namespace, english: Signature, contexts: [FallbackClass],
        skip: UnwrappedReason?, line: Int
    ) {
        self.kind = kind
        self.module = module
        self.namespace = namespace
        self.english = english
        self.contexts = contexts
        self.skip = skip
        self.line = line
    }
}

/// Reads public declarations from interface text with swift-syntax (BG §6).
public enum InterfaceReader {
    /// Every public (or `open`) declaration of `interface` that BG §6.1 counts, in source
    /// order, with namespaces built from `config`'s groups. Throws
    /// ``BibliotekError/interfaceOutsideGroups(module:)`` when `interface.module` is in no
    /// group and ``BibliotekError/interfaceDoesNotParse(file:line:)`` on parse errors.
    public static func declarations(
        in interface: InterfaceText, config: BibliotekConfig
    ) throws(BibliotekError) -> [InterfaceDeclaration] {
        try InterfaceReading.read(interface, config: config).declarations.map(\.declaration)
    }
}

/// A word the lexicon lacks, with what needs it.
public struct BibliotekMissingWord: Hashable, Sendable {
    /// The lexicon lookup key: a lower-case word (`session`) or an acronym (`URL`).
    public var english: String
    /// True if the lexicon has several entries for it (ambiguous) rather than none.
    public var ambiguous: Bool
    /// What uses it, in first-use order: `module SwiftUI` or `<namespace> <signature>`.
    public var usedBy: [String]
    /// For an ambiguous word: the sense tags of its entries, in lexicon order (an entry with no
    /// `sense` contributes `""`), so a person can write the `senses` choice. Empty otherwise.
    public var senses: [String]

    public init(english: String, ambiguous: Bool, usedBy: [String], senses: [String] = []) {
        self.english = english
        self.ambiguous = ambiguous
        self.usedBy = usedBy
        self.senses = senses
    }
}

/// One file the generator writes. `path` is relative to the ביבליאטעק source root
/// (`Sources/ביבליאָטעק/` in the repository): `<target>/<target>.swift` (BG §8).
public struct GeneratedFile: Hashable, Sendable {
    public var path: String
    public var text: String

    public init(path: String, text: String) {
        self.path = path
        self.text = text
    }
}

/// Everything one generator run produces.
public struct BibliotekGeneration: Hashable, Sendable {
    /// One file per wrapper module in ``BibliotekConfig/groups`` order (groups with no wrapper
    /// and no re-export still get a file), then the umbrella's file.
    public var files: [GeneratedFile]
    public var manifest: BibliotekManifest

    public init(files: [GeneratedFile], manifest: BibliotekManifest) {
        self.files = files
        self.manifest = manifest
    }
}

/// The generator (BG §7). Pure: no file system, no subprocess, no clock. The same inputs give
/// byte-identical output (W08.4).
public enum BibliotekGenerator {
    /// Reads `interfaces`, wraps every declaration matching `selection` whose words translate
    /// with `lexicon` (``NameConverter``), and returns the Swift sources and the manifest.
    ///
    /// Throws, in this order of checks: configuration and interface errors; a group name or
    /// the umbrella word that does not translate; a selected symbol found in no interface;
    /// a collision of two Yiddish signatures in one namespace. Missing words are **not**
    /// errors: the symbol goes to ``BibliotekManifest/unwrapped`` with the words.
    /// `sdkVersion` is copied into the manifest as given.
    ///
    /// `typeCorrections` (D-0074 item 5) are the compiler's types of Clang-synthesized
    /// declarations, from ``typeProbes(interfaces:config:selection:lexicon:)`` type-checked by the
    /// caller; each one that matches a wrapped declaration is applied to its wrapper and recorded
    /// in ``BibliotekManifest/typeCorrections``.
    public static func generate(
        interfaces: [InterfaceText], config: BibliotekConfig, selection: [SelectedSymbol], lexicon: Lexicon,
        sdkVersion: String, typeCorrections: [BibliotekTypeCorrection] = []
    ) throws(BibliotekError) -> BibliotekGeneration {
        try BibliotekGenerating.generate(
            interfaces: interfaces, config: config, selection: selection, lexicon: lexicon, sdkVersion: sdkVersion,
            typeCorrections: typeCorrections)
    }

    /// D-0074 item 5: a probe for each wrapped declaration of a Clang synthesis (an interface
    /// labelled `clang:<Module>`) whose type text has `Swift.Double`. The caller type-checks each
    /// probe's ``BibliotekTypeProbe/assignments`` and passes the corrections to
    /// ``generate(interfaces:config:selection:lexicon:sdkVersion:typeCorrections:)``.
    public static func typeProbes(
        interfaces: [InterfaceText], config: BibliotekConfig, selection: [SelectedSymbol], lexicon: Lexicon
    ) throws(BibliotekError) -> [BibliotekTypeProbe] {
        try BibliotekGenerating.typeProbes(interfaces: interfaces, config: config, selection: selection, lexicon: lexicon)
    }

    /// Every lexicon word the generator would need and does not have: for each group name and
    /// for each selected symbol, the English words that are missing or ambiguous (BG §15). For
    /// `gikh bridge --missing-words` and the translator; never throws for a missing word.
    /// Throws only what ``generate(interfaces:config:selection:lexicon:sdkVersion:)`` throws
    /// before translating (configuration, interfaces, symbols not found).
    public static func missingWords(
        interfaces: [InterfaceText], config: BibliotekConfig, selection: [SelectedSymbol], lexicon: Lexicon
    ) throws(BibliotekError) -> [BibliotekMissingWord] {
        try BibliotekGenerating.missingWords(interfaces: interfaces, config: config, selection: selection, lexicon: lexicon)
    }

    /// The name SwiftPM and Xcode give the module of a target named `target` (D-0022). Equal to
    /// W04's ``ModuleName/compiled(_:)`` for every name Gikh's orthography allows: every
    /// scalar that is not valid in a C99 identifier becomes `_` (in Yiddish names: ״ U+05F4 and
    /// ־ U+05BE); Hebrew letters U+05D0–U+05EA, U+05F0–U+05F2 and the points U+05B0–U+05B9,
    /// U+05BB–U+05BD, U+05BF, U+05C1–U+05C2, ASCII letters, digits and `_` are kept; a leading
    /// digit gets a `_` in front (BG §8.2). `״יסוד` → `_יסוד`.
    public static func compiledModuleName(ofTarget target: String) -> String {
        var result = String.UnicodeScalarView()
        for scalar in target.unicodeScalars {
            let v = scalar.value
            let kept =
                HebrewText.isASCIILetter(scalar) || HebrewText.isASCIIDigit(scalar) || scalar == "_"
                || (0x05D0...0x05EA).contains(v) || (0x05F0...0x05F2).contains(v) || (0x05B0...0x05B9).contains(v)
                || (0x05BB...0x05BD).contains(v) || v == 0x05BF || (0x05C1...0x05C2).contains(v)
            result.append(kept ? scalar : "_")
        }
        if let first = result.first, HebrewText.isASCIIDigit(first) { result.insert("_", at: result.startIndex) }
        return String(result)
    }
}
