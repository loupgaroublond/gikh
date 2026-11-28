// Internal: signature and namespace grammar (docs/lexicon-format.md 7) and the project
// dictionary loader (section 8).

enum SignatureGrammar {
    private static func isNameScalar(_ s: Unicode.Scalar) -> Bool {
        switch s {
        case "(", ")", ":", ".", ",": return false
        default: return !s.properties.isWhitespace
        }
    }

    /// `base [ "(" { label ":" } ")" ]`, or nil if `text` does not match.
    static func parse(_ text: String) -> Signature? {
        let scalars = Array(text.unicodeScalars)
        var i = 0
        while i < scalars.count, isNameScalar(scalars[i]) { i += 1 }
        let base = HebrewText.string(scalars[..<i])
        if i == scalars.count {
            return base.isEmpty ? nil : Signature(baseName: base, argumentLabels: nil)
        }
        guard scalars[i] == "(" else { return nil }
        i += 1
        var labels: [String] = []
        while i < scalars.count, scalars[i] != ")" {
            let start = i
            while i < scalars.count, isNameScalar(scalars[i]) { i += 1 }
            guard i > start, i < scalars.count, scalars[i] == ":" else { return nil }
            labels.append(HebrewText.string(scalars[start..<i]))
            i += 1
        }
        // `)` must be the last scalar.
        guard i == scalars.count - 1 else { return nil }
        return Signature(baseName: base, argumentLabels: labels)
    }

    /// `[A-Za-z_][A-Za-z0-9_]*`.
    static func isASCIIIdentifier(_ text: String) -> Bool {
        guard let first = text.unicodeScalars.first,
            HebrewText.isASCIILetter(first) || first == "_"
        else { return false }
        return text.unicodeScalars.allSatisfy {
            HebrewText.isASCIILetter($0) || HebrewText.isASCIIDigit($0) || $0 == "_"
        }
    }

    /// One or more `.`-separated components of ASCII letters, digits and `_`, none starting
    /// with a digit. (`#keyword` is not valid namespace text.)
    static func isValidNamespace(_ text: String) -> Bool {
        let components = text.split(separator: ".", omittingEmptySubsequences: false)
        return components.allSatisfy { isASCIIIdentifier(String($0)) }
    }
}

enum ProjectDictionaryLoader {
    static let keys: Set<String> = ["namespace", "english", "yiddish", "note"]

    /// The validated entries of a project dictionary, in file order (docs/lexicon-format.md 8).
    static func entries(_ source: SourceText) throws(GikhError) -> [DictionaryEntry] {
        let yaml = try YAMLFile(source)
        let items = try YAMLTopLevel.read(yaml, knownKeys: ["format", "names"], tier: nil, listKey: "names")
        var result: [DictionaryEntry] = []
        for item in items {
            let location = item.location
            try item.checkKeys(keys)
            for key in ["namespace", "english", "yiddish"] where !item.has(key) {
                throw .missingKey(location, key: key)
            }
            let namespace = try item.string("namespace") ?? ""
            guard SignatureGrammar.isValidNamespace(namespace) else {
                throw .invalidNamespace(text: namespace, location: location)
            }
            let englishText = try item.string("english") ?? ""
            guard let english = SignatureGrammar.parse(englishText), !english.baseName.isEmpty,
                SignatureGrammar.isASCIIIdentifier(english.baseName),
                (english.argumentLabels ?? []).allSatisfy({ $0 == "_" || SignatureGrammar.isASCIIIdentifier($0) })
            else { throw .invalidSignature(text: englishText, location: location) }
            let yiddishText = try item.string("yiddish") ?? ""
            for (offset, scalar) in yiddishText.unicodeScalars.enumerated()
            where Orthography.isForbiddenFormatCharacter(scalar) {
                throw .invalidValue(
                    location, key: "yiddish", problem: .disallowedCharacter(scalarOffset: offset, scalar: scalar))
            }
            let stored = Orthography.normalize(yiddishText)
            if !HebrewText.sameScalars(stored, yiddishText) {
                throw .invalidValue(location, key: "yiddish", problem: .notStoredForm(storedForm: stored))
            }
            guard let yiddish = SignatureGrammar.parse(yiddishText) else {
                throw .invalidSignature(text: yiddishText, location: location)
            }
            if let note = try item.string("note"), HebrewText.isBlank(note) {
                throw .invalidValue(location, key: "note", problem: .empty)
            }
            result.append(
                DictionaryEntry(
                    dictionary: .project, namespace: Namespace(namespace), english: english, yiddish: yiddish,
                    location: location))
        }
        return result
    }
}
