// W02 skeleton: the error family and the value types errors carry.
// Specification: docs/lexicon-format.md ("Errors"). Test plan: docs/w02-test-plan.md.

/// Where something was read from: a file label and a 1-based line number.
///
/// `file` is the label the caller passed in ``SourceText/file`` (for files read from disk by
/// ``Lexicon/load(directory:)``, the path as given). `line` is 1-based. For an entry it is the
/// line on which the entry's mapping starts, i.e. the line holding its `-` in a block sequence.
/// For a top-level key it is the line of that key. For a problem with the document as a whole
/// (empty file, missing top-level key) it is 1.
public struct SourceLocation: Hashable, Sendable, CustomStringConvertible {
    public var file: String
    public var line: Int

    public init(file: String, line: Int) {
        self.file = file
        self.line = line
    }

    /// `"<file>:<line>"`.
    public var description: String { "\(file):\(line)" }
}

/// Identifies one lexicon entry in an error or a report.
///
/// Equality compares every field, so tests can build the expected value from the fixture
/// (tier, file label, line of the entry's `-`, and the entry's `yiddish`, `english`, `sense`
/// exactly as written in the file).
public struct EntryReference: Hashable, Sendable, CustomStringConvertible {
    public var tier: Tier
    public var location: SourceLocation
    public var yiddish: String
    public var english: String?
    public var sense: String?

    public init(tier: Tier, location: SourceLocation, yiddish: String, english: String?, sense: String?) {
        self.tier = tier
        self.location = location
        self.yiddish = yiddish
        self.english = english
        self.sense = sense
    }

    /// Human-readable, e.g. `canonical.yaml:12 זיצונג ↔ session`. Not asserted by tests.
    public var description: String {
        "\(location) \(yiddish) ↔ \(english ?? "—")" + (sense.map { " (\($0))" } ?? "")
    }
}

/// The YAML value kind a key was expected to hold.
public enum ValueKind: String, Hashable, Sendable {
    case string, boolean, integer, list, mapping
}

/// What is wrong with one value in a lexicon or dictionary file. See docs/lexicon-format.md,
/// "Validation rules", for which rule produces which problem.
public enum ValueProblem: Hashable, Sendable {
    /// The string is empty (or only whitespace).
    case empty
    /// The string is not in the stored form; `storedForm` is ``Orthography/normalize(_:)`` of it.
    case notStoredForm(storedForm: String)
    /// The scalar at `scalarOffset` (0-based, counted in Unicode scalars of the value) is not
    /// allowed here. Covers format characters, Latin letters, digits, maqaf, underscore,
    /// whitespace, a leading or trailing ״, a mark that is not part of an allowed pointed letter.
    case disallowedCharacter(scalarOffset: Int, scalar: Unicode.Scalar)
    /// The word's final/non-final letters are wrong; `expected` is
    /// ``Orthography/applyingFinalForms(_:)`` of it.
    case wrongFinalForms(expected: String)
    /// `english` is neither all lower-case ASCII letters (a word) nor two or more upper-case
    /// ASCII letters (an acronym).
    case invalidEnglishWord
    /// `keyword: true` on an entry whose `english` is missing or is an acronym.
    case keywordNeedsLowerCaseEnglish
    /// A variant equals the entry's own `yiddish`.
    case variantIsOfficialSpelling
    /// The same variant is listed twice in one entry.
    case duplicateVariant
    /// `origin` is not one of the values of ``Origin``.
    case unknownOrigin(String)
}

/// Every error W02 code throws. One family, so tests can assert on structure with `==`.
///
/// Errors are thrown for the **first** problem found. Within a file, problems are checked in
/// document order: top-level keys first, then entries in order, and within an entry in the
/// order of the rules table in docs/lexicon-format.md. Cross-entry problems (duplicates,
/// variant conflicts) are checked after every entry of the file is individually valid.
public enum GikhError: Error, Hashable, Sendable {

    // MARK: Names (W02.2)

    /// `name` contains a forbidden format character (see
    /// ``Orthography/isForbiddenFormatCharacter(_:)``). `scalarOffset` is the 0-based index, in
    /// Unicode scalars of `name`, of the first such character; `scalar` is that character.
    case formatCharacterInName(name: String, scalarOffset: Int, scalar: Unicode.Scalar)

    // MARK: Reading files

    /// A file given by path could not be read.
    case fileUnreadable(path: String)
    /// The text is not valid YAML. `message` comes from the YAML parser and is not asserted by
    /// tests; `line` is 1-based when the parser reports one.
    case yamlSyntax(file: String, line: Int?, message: String)
    /// The document is not a mapping at the top level, or a list item is not a mapping, or
    /// `entries`/`names` is not a list. `location` is the offending node.
    case notAMapping(SourceLocation)
    /// `format` is missing or is not the integer `1`. `found` is the value as written, or nil.
    case unsupportedFormat(file: String, found: String?)
    /// `tier` is missing or does not match the file's role. `found` is the value as written.
    case tierMismatch(file: String, expected: Tier, found: String?)
    /// A key that the format does not define (top level or inside an entry).
    case unknownKey(SourceLocation, key: String)
    /// A required key is absent.
    case missingKey(SourceLocation, key: String)
    /// A key holds the wrong kind of value.
    case wrongType(SourceLocation, key: String, expected: ValueKind)
    /// A key holds a value of the right kind that breaks a rule.
    case invalidValue(SourceLocation, key: String, problem: ValueProblem)

    // MARK: Lexicon, across entries of one tier

    /// Two entries of the same tier have the same sense key (see docs/lexicon-format.md,
    /// "Sense keys"). `first` is the earlier one in the file.
    case duplicateSense(first: EntryReference, second: EntryReference)
    /// One spelling is claimed by two entries of the same tier with different official
    /// spellings: either both list it as a variant, or one lists it as a variant and it is the
    /// other's `yiddish`. `first` is the earlier entry in the file.
    case variantConflict(variant: String, first: EntryReference, second: EntryReference)

    // MARK: Names maps (W02.6)

    /// A signature text that does not parse (see ``Signature/init(parsing:)``).
    case invalidSignature(text: String, location: SourceLocation?)
    /// A namespace text that is not valid (see ``Namespace``).
    case invalidNamespace(text: String, location: SourceLocation?)
    /// An entry whose English and Yiddish signatures differ in shape: one has an argument list
    /// and the other does not, or the label counts differ.
    case signatureShapeMismatch(DictionaryEntry)
    /// Two entries in one namespace have the same Yiddish signature. `first` comes earlier in
    /// the input order.
    case duplicateYiddishName(namespace: Namespace, first: DictionaryEntry, second: DictionaryEntry)
    /// Two entries in one namespace have the same English signature. `first` comes earlier.
    case duplicateEnglishName(namespace: Namespace, first: DictionaryEntry, second: DictionaryEntry)
}
