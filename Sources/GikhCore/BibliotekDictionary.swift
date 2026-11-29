// W07 skeleton: dictionary 2 derived from ביבליאטעק Swift sources (W07.3), and the form check
// that sources contain only wrapper forms (W07.1).
// Specification: docs/bibliotek-generator.md (cited as BG §7.3, §9.4, §11).

/// Dictionary 2 derived from Swift source text: the design doc's "source files are the
/// dictionary". Works on generated sources and on a project's own `ביבליאטעק/` extensions.
public enum BibliotekDictionary {

    /// The namespace of module-name entries (english `Foundation` ↔ yiddish `״יסוד`).
    public static let moduleNamespace = Namespace("#module")

    /// Derives dictionary 2 from `sources` (BG §9.4). Each source's `file` label must be
    /// `<target>/<file>.swift`; `<target>` is the Yiddish module name. Module entries come
    /// first, in `sources` order (one per distinct target whose file `@_exported import`s
    /// the first module of a group of `config`); then one entry per wrapper declaration, in
    /// source order, overloads of one (namespace, English signature) merged into the first.
    /// All entries have `dictionary: .bibliotek` and `location` = the declaration's line.
    ///
    /// Throws ``BibliotekError/notAWrapperForm(_:description:)`` for any declaration that is not
    /// a BG §7.3 form (so this is also a strict reader), and
    /// ``BibliotekError/twoYiddishNames(namespace:english:first:second:)``. Duplicate Yiddish
    /// signatures are left for ``NameMap/init(entries:)`` to reject.
    public static func derive(from sources: [SourceText], config: BibliotekConfig) throws(BibliotekError)
        -> [DictionaryEntry]
    {
        try BibliotekForms.derive(from: sources, config: config)
    }
}

/// One declaration in a ביבליאטעק source that W07.1 forbids or that is not a wrapper form.
public struct FormViolation: Hashable, Sendable {
    public enum Kind: String, Hashable, Sendable, CaseIterable {
        /// `struct`, `class`, `enum`, `actor` (the W07.1 list), `protocol` or `macro`.
        case typeDeclaration = "type-declaration"
        /// A stored property, `let`, `deinit`, operator or precedence group declaration.
        case storage
        /// A function, initializer, property or subscript whose body is not exactly one
        /// forwarding expression (BG §7.3), or that lacks `@_transparent`.
        case notForwarding = "not-forwarding"
        /// Anything else outside BG §11's grammar: `#if`, a non-`public` declaration, a nested
        /// extension, code at top level.
        case other
    }

    public var kind: Kind
    public var location: SourceLocation
    /// The first line of the offending declaration, trimmed, for the report.
    public var excerpt: String

    public init(kind: Kind, location: SourceLocation, excerpt: String) {
        self.kind = kind
        self.location = location
        self.excerpt = excerpt
    }
}

/// W07.1's check (BG §11).
public enum BibliotekFormCheck {
    /// Every violation in `source`, in source order. Empty means the file has only imports,
    /// `public typealias` declarations and forwarding members (top level or in extensions).
    /// A file that does not parse gives one `.other` violation at the first error's line.
    public static func violations(in source: SourceText) -> [FormViolation] {
        BibliotekForms.violations(in: source)
    }
}
