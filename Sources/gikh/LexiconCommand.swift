import Foundation
import GikhCore

/// `gikh lexicon --check <directory>`: loads the three tier files of `directory`, prints every
/// load error or tier conflict on its own line (`<file>:<line>: ...` where the location is
/// known), and returns 0 only if the lexicon loads with no error and no conflict.
func lexiconCommand(_ arguments: [String]) -> Int32 {
    guard arguments.count == 2, arguments[0] == "--check" else {
        fail("lexicon takes --check <directory>\n\(usage)", status: 64)
    }
    let directory = absoluteURL(arguments[1])
    let lexicon: Lexicon
    do {
        lexicon = try Lexicon.load(directory: directory)
    } catch {
        print(describe(error))
        return 1
    }
    for conflict in lexicon.conflicts {
        print(describe(conflict))
    }
    if !lexicon.conflicts.isEmpty { return 1 }
    print(
        "\(directory.path): \(lexicon.entries.count) entries, \(lexicon.candidates.count) candidates, no conflicts")
    return 0
}

private func describe(_ reference: EntryReference) -> String {
    var text = "\(reference.location) [\(reference.tier.rawValue)] \(reference.yiddish)"
    if let english = reference.english { text += " = \(english)" }
    if let sense = reference.sense { text += " (sense: \(sense))" }
    return text
}

private func describe(_ conflict: TierConflict) -> String {
    let kind: String
    switch conflict.kind {
    case .sameSense: kind = "same sense, different Yiddish"
    case .duplicate: kind = "duplicate of a canonical entry"
    case .spellingClash: kind = "spelling clash (official spelling vs variant)"
    }
    return "\(conflict.suggested.location): conflict: \(kind); suggested entry dropped: "
        + "\(describe(conflict.suggested)); canonical entry: \(describe(conflict.canonical))"
}

private func scalarName(_ scalar: Unicode.Scalar) -> String {
    "U+" + String(format: "%04X", scalar.value)
}

private func describe(_ problem: ValueProblem) -> String {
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

private func describe(_ error: GikhError) -> String {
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
        return "\(location): error: '\(key)' \(describe(problem))"
    case .duplicateSense(let first, let second):
        return "\(second.location): error: same sense as an earlier entry: "
            + "\(describe(second)); earlier: \(describe(first))"
    case .variantConflict(let variant, let first, let second):
        return "\(second.location): error: spelling '\(variant)' is claimed by two entries: "
            + "\(describe(second)); earlier: \(describe(first))"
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
