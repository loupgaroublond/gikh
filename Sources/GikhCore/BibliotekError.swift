// W07 skeleton: errors of the ביבליאטעק generator, its files and dictionary 5.
// Specification: docs/bibliotek-generator.md (cited as BG §N).

/// Every error the W07 code throws. A separate family from ``GikhError`` (whose cases W02's
/// locked test support switches over exhaustively). The **first** problem found is thrown.
/// `SourceLocation`s use the label of the ``SourceText`` read and a 1-based line.
public enum BibliotekError: Error, Hashable, Sendable {

    // MARK: Reading the generator's YAML files (BG §4, §5, §8, §12)

    /// The text is not valid YAML. `message` is not asserted by tests.
    case yamlSyntax(file: String, line: Int?, message: String)
    /// The document, a list item or a nested value is not the kind the format needs.
    case malformed(SourceLocation, key: String, expected: String)
    /// A key the format does not define.
    case unknownKey(SourceLocation, key: String)
    /// A required key is absent.
    case missingKey(SourceLocation, key: String)
    /// `format` is missing or is not `1`.
    case unsupportedFormat(file: String, found: String?)
    /// A value that breaks a rule of the format. `problem` is a short fixed phrase listed in
    /// BG for each rule (for example `"not a namespace"`, `"not a signature"`).
    case invalidValue(SourceLocation, key: String, problem: String)

    /// The entries of a file failed ``NameMap/init(entries:)`` (a duplicate or a shape mismatch).
    case nameMap(GikhError)

    // MARK: Configuration (BG §4)

    /// One module is listed in two groups.
    case moduleInTwoGroups(module: String, first: String, second: String)
    /// A group re-exports a group that is not in the configuration, or itself.
    case unknownReexport(group: String, reexport: String)
    /// A fallback class is used by the generator but has no task in the configuration.
    case fallbackClassWithoutTask(FallbackClass)

    // MARK: Interfaces (BG §6)

    /// An interface given to the generator belongs to no group of the configuration.
    case interfaceOutsideGroups(module: String)
    /// swift-syntax reported errors parsing an interface. `line` is the first error's line.
    case interfaceDoesNotParse(file: String, line: Int)

    // MARK: Generation (BG §7)

    /// A selected symbol matches no declaration in the interfaces.
    case selectedSymbolNotFound(namespace: Namespace, english: Signature, location: SourceLocation)
    /// A selected symbol is listed twice.
    case selectedTwice(namespace: Namespace, english: Signature, first: SourceLocation, second: SourceLocation)
    /// A group's English name (or the umbrella word) does not translate: no lexicon word,
    /// several, or a result that is not a valid Yiddish name. `words` are the English words
    /// that failed.
    case moduleNameUntranslatable(group: String, words: [String])
    /// A selection item chooses sense `sense` for `word` (BG §5.1), and the lexicon (canonical and
    /// surviving suggested) has no entry with that `english` and that `sense`. `location` is the
    /// item's `-` line.
    case unknownSense(SourceLocation, word: String, sense: String)
    /// A selection item chooses a sense for `word`, and `word` is not a lookup key of the item's
    /// base name or labels. `location` is the item's `-` line.
    case senseForUnusedWord(SourceLocation, word: String)
    /// Two selected English declarations in one namespace get the same Yiddish signature (the
    /// design doc's "genuine collision"). Nothing is written.
    case collision(namespace: Namespace, yiddish: Signature, first: Signature, second: Signature)

    // MARK: Derivation from sources (BG §9)

    /// A declaration in a ביבליאטעק source that is not one of the wrapper forms of BG §7.3.
    case notAWrapperForm(SourceLocation, description: String)
    /// Two wrappers in one namespace give one English signature two Yiddish signatures.
    case twoYiddishNames(namespace: Namespace, english: Signature, first: Signature, second: Signature)
}
