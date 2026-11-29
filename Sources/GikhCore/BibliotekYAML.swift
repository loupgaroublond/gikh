// Internal: reading the W07 YAML files (bibliotek/config.yaml, selection.yaml, manifest.yaml,
// macros-and-selectors.yaml) with Yams, with `BibliotekError`s located at lines.
// Specification: docs/bibliotek-generator.md §4, §5, §9.1, §12.1.

import Yams

struct BibliotekYAML {
    let yaml: YAMLFile

    init(_ source: SourceText) throws(BibliotekError) {
        do {
            yaml = try YAMLFile(source)
        } catch {
            if case .yamlSyntax(let file, let line, let message) = error {
                throw .yamlSyntax(file: file, line: line, message: message)
            }
            throw .yamlSyntax(file: source.file, line: nil, message: "\(error)")
        }
    }

    var file: String { yaml.file }

    func location(_ line: Int) -> SourceLocation { SourceLocation(file: yaml.file, line: line) }

    func location(of node: Node) -> SourceLocation { location(yaml.line(of: node)) }

    /// The file-level rules shared by every W07 file: the document is a mapping; only `known`
    /// keys (`unknownKey` at the key's line); every key of `required` present (`missingKey` at
    /// line 1); `format` is `1` (`unsupportedFormat`). Returns the values by key.
    func topLevel(known: [String], required: [String]) throws(BibliotekError) -> [String: Node] {
        guard let root = yaml.root, case .mapping(let mapping) = root else {
            throw .malformed(location(1), key: "", expected: "mapping")
        }
        var values: [String: Node] = [:]
        for pair in mapping {
            let key = pair.key.scalarText ?? "\(pair.key)"
            guard known.contains(key) else { throw .unknownKey(location(of: pair.key), key: key) }
            values[key] = pair.value
        }
        guard let format = values["format"] else { throw .unsupportedFormat(file: file, found: nil) }
        guard let text = format.scalarText, text == "1" else {
            throw .unsupportedFormat(file: file, found: format.scalarText ?? "\(format)")
        }
        for key in required where values[key] == nil {
            throw .missingKey(location(1), key: key)
        }
        return values
    }

    /// The items of the list under `key`, each a mapping, located at its `-` line. An empty
    /// flow list `[]` gives no items.
    func items(_ node: Node, key: String) throws(BibliotekError) -> [BibliotekYAMLItem] {
        guard case .sequence(let sequence) = node else {
            throw .malformed(location(of: node), key: key, expected: "list")
        }
        var result: [BibliotekYAMLItem] = []
        for item in sequence {
            let itemLocation = location(yaml.itemLine(of: item))
            guard case .mapping(let mapping) = item else {
                throw .malformed(itemLocation, key: key, expected: "mapping")
            }
            result.append(BibliotekYAMLItem(mapping: mapping, location: itemLocation))
        }
        return result
    }

    /// The scalar items of a list value.
    func strings(_ node: Node, key: String) throws(BibliotekError) -> [String] {
        guard case .sequence(let sequence) = node else {
            throw .malformed(location(of: node), key: key, expected: "list")
        }
        var result: [String] = []
        for item in sequence {
            guard let text = item.scalarText else { throw .malformed(location(of: item), key: key, expected: "scalar") }
            result.append(text)
        }
        return result
    }

    func scalar(_ node: Node, key: String) throws(BibliotekError) -> String {
        guard let text = node.scalarText else { throw .malformed(location(of: node), key: key, expected: "scalar") }
        return text
    }
}

/// One list item: its keys in document order, located at its `-` line.
struct BibliotekYAMLItem {
    let pairs: [(key: String, value: Node)]
    let location: SourceLocation

    init(mapping: Node.Mapping, location: SourceLocation) {
        pairs = mapping.map { (key: $0.key.scalarText ?? "\($0.key)", value: $0.value) }
        self.location = location
    }

    func value(_ key: String) -> Node? { pairs.first { $0.key == key }?.value }

    /// `unknownKey` for the first key not in `known`, then `missingKey` for the first of
    /// `required` that is absent.
    func checkKeys(known: [String], required: [String]) throws(BibliotekError) {
        for pair in pairs where !known.contains(pair.key) {
            throw .unknownKey(location, key: pair.key)
        }
        for key in required where value(key) == nil {
            throw .missingKey(location, key: key)
        }
    }

    func string(_ key: String) throws(BibliotekError) -> String? {
        guard let node = value(key) else { return nil }
        guard let text = node.scalarText else { throw .malformed(location, key: key, expected: "scalar") }
        return text
    }

    func strings(_ key: String) throws(BibliotekError) -> [String]? {
        guard let node = value(key) else { return nil }
        guard case .sequence(let sequence) = node else { throw .malformed(location, key: key, expected: "list") }
        var result: [String] = []
        for item in sequence {
            guard let text = item.scalarText else { throw .malformed(location, key: key, expected: "scalar") }
            result.append(text)
        }
        return result
    }
}

/// Small value rules shared by the W07 files.
enum BibliotekRules {
    /// Four ASCII digits.
    static func isTaskID(_ text: String) -> Bool {
        text.unicodeScalars.count == 4 && text.unicodeScalars.allSatisfy(HebrewText.isASCIIDigit)
    }

    /// A lexicon lookup key (docs/lexicon-format.md §3.3): lower-case ASCII letters, or two or
    /// more upper-case ASCII letters.
    static func isLookupKey(_ text: String) -> Bool {
        let scalars = Array(text.unicodeScalars)
        guard !scalars.isEmpty else { return false }
        if scalars.allSatisfy(HebrewText.isASCIILower) { return true }
        return scalars.count >= 2 && scalars.allSatisfy(HebrewText.isASCIIUpper)
    }

    /// A `Signature` whose base and labels are ASCII identifiers (labels may be `_`); the base
    /// may not be empty.
    static func englishSignature(_ text: String) -> Signature? {
        guard let signature = SignatureGrammar.parse(text), SignatureGrammar.isASCIIIdentifier(signature.baseName),
            (signature.argumentLabels ?? []).allSatisfy({ $0 == "_" || SignatureGrammar.isASCIIIdentifier($0) })
        else { return nil }
        return signature
    }

    /// Compares two strings by Unicode scalar values.
    static func scalarLess(_ a: String, _ b: String) -> Bool {
        a.unicodeScalars.lexicographicallyPrecedes(b.unicodeScalars)
    }

    static func sameScalars(_ a: String, _ b: String) -> Bool {
        a.unicodeScalars.elementsEqual(b.unicodeScalars)
    }
}
