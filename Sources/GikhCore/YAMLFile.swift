// Internal: reading the YAML files of docs/lexicon-format.md with Yams, keeping line numbers.

import Yams

/// One parsed YAML file with its label, its lines (for locating an item's `-`) and its root.
struct YAMLFile {
    let file: String
    let root: Node?
    private let lines: [[Unicode.Scalar]]

    init(_ source: SourceText) throws(GikhError) {
        file = source.file
        lines = YAMLFile.splitLines(source.text)
        do {
            root = try Yams.compose(yaml: source.text)
        } catch let error as YamlError {
            throw .yamlSyntax(file: source.file, line: YAMLFile.line(of: error), message: "\(error)")
        } catch {
            throw .yamlSyntax(file: source.file, line: nil, message: "\(error)")
        }
    }

    func location(_ line: Int) -> SourceLocation { SourceLocation(file: file, line: line) }

    /// The document as a whole: line 1.
    var documentLocation: SourceLocation { location(1) }

    /// The line of `node` (1-based), or 1 when Yams has no mark for it.
    func line(of node: Node) -> Int { node.mark?.line ?? 1 }

    /// The line of the `-` that introduces `node` as a block-sequence item. For an item that
    /// starts on the line of its `-` (every entry in the fixtures and the real lexicon) this is
    /// the node's own line; for an item whose content starts on a later line, the scan goes back
    /// over whitespace to the `-`. Falls back to the node's own line.
    func itemLine(of node: Node) -> Int {
        guard let mark = node.mark else { return 1 }
        var lineIndex = mark.line - 1
        var column = mark.column - 2  // 0-based index of the scalar before the node
        while lineIndex >= 0, lineIndex < lines.count {
            let line = lines[lineIndex]
            if column >= line.count { column = line.count - 1 }
            while column >= 0 {
                let s = line[column]
                if s == "-" { return lineIndex + 1 }
                if s != " " && s != "\t" { return mark.line }
                column -= 1
            }
            lineIndex -= 1
            if lineIndex >= 0 { column = lines[lineIndex].count - 1 }
        }
        return mark.line
    }

    private static func splitLines(_ text: String) -> [[Unicode.Scalar]] {
        var result: [[Unicode.Scalar]] = [[]]
        for s in text.unicodeScalars {
            if s == "\n" {
                result.append([])
            } else if s != "\r" {
                result[result.count - 1].append(s)
            }
        }
        return result
    }

    private static func line(of error: YamlError) -> Int? {
        switch error {
        case .scanner(_, _, let mark, _), .parser(_, _, let mark, _), .composer(_, _, let mark, _):
            return mark.line
        case .duplicatedKeysInMapping(_, let context):
            return context.mark.line
        default:
            return nil
        }
    }
}

extension Node {
    /// The text of a scalar node as written; nil for anything else.
    var scalarText: String? {
        if case .scalar(let scalar) = self { return scalar.string }
        return nil
    }

    var isSequence: Bool {
        if case .sequence = self { return true }
        return false
    }
}

/// The mapping of one list item (an entry), with its location.
struct YAMLEntry {
    let pairs: [(key: String, keyNode: Node, value: Node)]
    let location: SourceLocation

    init(mapping: Node.Mapping, location: SourceLocation) {
        pairs = mapping.map { (key: $0.key.scalarText ?? "\($0.key)", keyNode: $0.key, value: $0.value) }
        self.location = location
    }

    func has(_ key: String) -> Bool { pairs.contains { $0.key == key } }

    func value(_ key: String) -> Node? { pairs.first { $0.key == key }?.value }

    /// Fails with `unknownKey` for the first key (in document order) not in `known`.
    func checkKeys(_ known: Set<String>) throws(GikhError) {
        for pair in pairs where !known.contains(pair.key) {
            throw .unknownKey(location, key: pair.key)
        }
    }

    /// The scalar text of `key`, nil if absent; `wrongType(.string)` if not a scalar.
    func string(_ key: String) throws(GikhError) -> String? {
        guard let node = value(key) else { return nil }
        guard let text = node.scalarText else { throw .wrongType(location, key: key, expected: .string) }
        return text
    }

    /// The scalar items of the list `key`, nil if absent; `wrongType` for a non-list or a
    /// non-scalar item.
    func strings(_ key: String) throws(GikhError) -> [String]? {
        guard let node = value(key) else { return nil }
        guard case .sequence(let sequence) = node else {
            throw .wrongType(location, key: key, expected: .list)
        }
        var result: [String] = []
        for item in sequence {
            guard let text = item.scalarText else { throw .wrongType(location, key: key, expected: .string) }
            result.append(text)
        }
        return result
    }
}

enum YAMLTopLevel {
    /// The file-level rules of docs/lexicon-format.md 6.1, in order. Returns the list items as
    /// entries located at their `-` lines.
    static func read(
        _ yaml: YAMLFile, knownKeys: [String], tier: Tier?, listKey: String, emptyListAllowed: Bool = false
    ) throws(GikhError) -> [YAMLEntry] {
        guard let root = yaml.root, case .mapping(let mapping) = root else {
            throw .notAMapping(yaml.documentLocation)
        }
        let pairs = Array(mapping)
        // Unknown keys, in document order.
        for pair in pairs {
            let key = pair.key.scalarText ?? "\(pair.key)"
            if !knownKeys.contains(key) {
                throw .unknownKey(yaml.location(yaml.line(of: pair.key)), key: key)
            }
        }
        func lookup(_ key: String) -> (key: Node, value: Node)? {
            pairs.first { $0.key.scalarText == key }
        }
        // format
        guard let format = lookup("format") else { throw .unsupportedFormat(file: yaml.file, found: nil) }
        guard let formatText = format.value.scalarText else {
            throw .wrongType(yaml.location(yaml.line(of: format.key)), key: "format", expected: .integer)
        }
        guard formatText == "1" else { throw .unsupportedFormat(file: yaml.file, found: formatText) }
        // tier
        if let tier {
            guard let found = lookup("tier") else {
                throw .tierMismatch(file: yaml.file, expected: tier, found: nil)
            }
            guard let text = found.value.scalarText else {
                throw .wrongType(yaml.location(yaml.line(of: found.key)), key: "tier", expected: .string)
            }
            guard text == tier.rawValue else { throw .tierMismatch(file: yaml.file, expected: tier, found: text) }
        }
        // the list
        guard let list = lookup(listKey) else { throw .missingKey(yaml.documentLocation, key: listKey) }
        // An empty list key (`names:` with nothing, or only a comment, after it; or `~`/`null`)
        // is no entries where the caller allows it (the project dictionary, D-0070 item 2).
        if emptyListAllowed, isNull(list.value) { return [] }
        guard case .sequence(let sequence) = list.value else {
            throw .wrongType(yaml.location(yaml.line(of: list.key)), key: listKey, expected: .list)
        }
        var entries: [YAMLEntry] = []
        for item in sequence {
            let location = yaml.location(yaml.itemLine(of: item))
            guard case .mapping(let itemMapping) = item else { throw .notAMapping(location) }
            entries.append(YAMLEntry(mapping: itemMapping, location: location))
        }
        return entries
    }

    /// A plain scalar that YAML reads as null: nothing, `~`, `null`, `Null` or `NULL`. A quoted
    /// scalar (`""`) is a string, not null.
    private static func isNull(_ node: Node) -> Bool {
        guard case .scalar(let scalar) = node, scalar.style == .plain else { return false }
        return ["", "~", "null", "Null", "NULL"].contains(scalar.string)
    }
}
