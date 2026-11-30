// The messages of the lexicon loaders as `gikh lexicon --check` prints them.

import Foundation

fileprivate func describeReference(_ reference: EntryReference) -> String {
    var text = "\(reference.location) [\(reference.tier.rawValue)] \(reference.yiddish)"
    if let english = reference.english { text += " = \(english)" }
    if let sense = reference.sense { text += " (sense: \(sense))" }
    return text
}

fileprivate func scalarName(_ scalar: Unicode.Scalar) -> String {
    "U+" + String(format: "%04X", scalar.value)
}

fileprivate func describeProblem(_ problem: ValueProblem) -> String {
    switch problem {
    case .empty: return "is empty"
    case .notStoredForm(let stored):
        return "is not in the stored form (expected scalars "
            + stored.unicodeScalars.map(scalarName).joined(separator: " ") + ")"
    case .disallowedCharacter(let offset, let scalar):
        return "has a disallowed character \(scalarName(scalar)) at scalar offset \(offset)"
    case .wrongFinalForms(let expected): return "has wrong final forms (expected \(expected))"
    case .invalidEnglishWord:
        return "is not one English word (all lower-case letters, or two or more upper-case letters)"
    case .keywordNeedsLowerCaseEnglish: return "is true but english is missing or not lower case"
    case .variantIsOfficialSpelling: return "lists the official spelling as a variant"
    case .duplicateVariant: return "lists the same variant twice"
    case .unknownOrigin(let value): return "has an unknown origin '\(value)'"
    }
}

public enum GikhErrorText {
    /// The text `gikh lexicon --check` prints for a load error (moved here from the CLI so that
    /// ``LexiconAddRejection/message`` can quote it, docs/tooling.md §5.2.2).
    public static func describe(_ error: GikhError) -> String {
    switch error {
    case .formatCharacterInName(let name, let offset, let scalar):
        return "error: name '\(name)' contains format character \(scalarName(scalar)) at scalar offset \(offset)"
    case .fileUnreadable(let path):
        return "\(path): error: cannot read the file"
    case .yamlSyntax(let file, let line, let message):
        let place = line.map { "\(file):\($0)" } ?? file
        return "\(place): error: YAML syntax: \(message.replacingOccurrences(of: "\n", with: " "))"
    case .notAMapping(let location):
        return "\(location): error: expected a mapping"
    case .unsupportedFormat(let file, let found):
        return "\(file):1: error: format must be 1 (found \(found ?? "nothing"))"
    case .tierMismatch(let file, let expected, let found):
        return "\(file):1: error: tier must be \(expected.rawValue) (found \(found ?? "nothing"))"
    case .unknownKey(let location, let key):
        return "\(location): error: unknown key '\(key)'"
    case .missingKey(let location, let key):
        return "\(location): error: missing key '\(key)'"
    case .wrongType(let location, let key, let expected):
        return "\(location): error: '\(key)' must be a \(expected.rawValue)"
    case .invalidValue(let location, let key, let problem):
        return "\(location): error: '\(key)' \(describeProblem(problem))"
    case .duplicateSense(let first, let second):
        return "\(second.location): error: same sense as an earlier entry: "
            + "\(describeReference(second)); earlier: \(describeReference(first))"
    case .variantConflict(let variant, let first, let second):
        return "\(second.location): error: spelling '\(variant)' is claimed by two entries: "
            + "\(describeReference(second)); earlier: \(describeReference(first))"
    case .invalidSignature(let text, let location):
        return "\(location.map { "\($0)" } ?? "?"): error: invalid signature '\(text)'"
    case .invalidNamespace(let text, let location):
        return "\(location.map { "\($0)" } ?? "?"): error: invalid namespace '\(text)'"
    case .signatureShapeMismatch(let entry):
        return "\(entry.location.map { "\($0)" } ?? "?"): error: signatures differ in shape: "
            + "\(entry.english) / \(entry.yiddish)"
    case .duplicateYiddishName(let namespace, let first, let second):
        return "\(second.location.map { "\($0)" } ?? "?"): error: Yiddish name \(second.yiddish) "
            + "already used in \(namespace) by \(first.english)"
    case .duplicateEnglishName(let namespace, let first, let second):
        return "\(second.location.map { "\($0)" } ?? "?"): error: English name \(second.english) "
            + "already mapped in \(namespace) to \(first.yiddish)"
    }
}
}
