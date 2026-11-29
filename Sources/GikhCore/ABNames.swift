// Internal: what A→B and B→A share (docs/a-to-b.md §4.2, §4.3, §6.2): dictionary lookups by
// name and role, the split of a name token into its bare text and its `$`/backtick decoration,
// declaration namespaces from the syntax tree, and the declarations whose signature dictionary 3
// may record.

import SwiftSyntax

/// A name token's text split into the bare name and what surrounds it.
struct DecoratedName {
    var prefix: String
    var bare: String
    var suffix: String

    /// `` `x` `` → ("`", "x", "`"); `$x` → ("$", "x", ""); `` `$x` `` is not a Swift spelling.
    init(_ text: String) {
        var scalars = Array(text.unicodeScalars)
        var prefix = ""
        var suffix = ""
        if scalars.count >= 2, scalars.first == "`", scalars.last == "`" {
            prefix = "`"
            suffix = "`"
            scalars = Array(scalars.dropFirst().dropLast())
        }
        if scalars.first == "$" {
            prefix += "$"
            scalars.removeFirst()
        }
        self.prefix = prefix
        self.bare = HebrewText.string(scalars)
        self.suffix = suffix
    }

    /// `$0`, `$1`, …: not names (AB §4.2).
    var isAnonymousClosureParameter: Bool {
        prefix.hasSuffix("$") && bare.unicodeScalars.allSatisfy { HebrewText.isASCIIDigit($0) }
    }

    func written(_ name: String) -> String { prefix + name + suffix }
}

/// The candidate lookups of AB §4.2 step 2 and §6.2 step 1, over dictionaries 2, 3 and 5.
struct ABEntryIndex {
    /// Dictionary 2 then 3, entries whose namespace does not start with `#`, in that order.
    let declarations: [DictionaryEntry]
    /// Every entry of dictionaries 2, 3 and 5 in namespace `#macro`, `#module` or `#selector…`.
    private let special: [DictionaryEntry]

    /// `respell` is applied to every Yiddish name and label of every entry (B→A passes the
    /// spelling of `fmt`, so entries compare with the names of a formatted file; AB §6.1).
    init(_ dictionaries: ABDictionaries, respell: ((String) -> String)? = nil) {
        var all = dictionaries.bibliotek + dictionaries.project + dictionaries.macrosAndSelectors
        if let respell {
            all = all.map { entry in
                var entry = entry
                entry.yiddish = Signature(
                    baseName: respell(entry.yiddish.baseName),
                    argumentLabels: entry.yiddish.argumentLabels?.map { $0 == "_" ? $0 : respell($0) })
                return entry
            }
        }
        declarations = all.filter { $0.dictionary != .macrosAndSelectors && !$0.namespace.path.hasPrefix("#") }
        special = all.filter { $0.namespace.path.hasPrefix("#") }
    }

    /// What `fmt` makes of the code words of `text` (normalization, recorded variants).
    static func formatted(_ text: String, spellings: SpellingTable) -> String {
        HebrewText.string(ModeBFormatter.spellWord(Array(text.unicodeScalars), spellings: spellings).scalars)
    }

    enum Direction { case toYiddish, toEnglish }

    /// The distinct texts (exact scalars, first-seen order) the entries give for `name` in `role`.
    /// `inSelector`: the member names of a `#selector(…)` expression look in `#selector…` entries
    /// first.
    func candidates(for name: String, role: NameRole, inSelector: Bool, direction: Direction) -> [String] {
        func key(_ entry: DictionaryEntry) -> Signature { direction == .toYiddish ? entry.english : entry.yiddish }
        func value(_ entry: DictionaryEntry) -> Signature { direction == .toYiddish ? entry.yiddish : entry.english }
        var result: [String] = []
        func add(_ text: String) {
            if !result.contains(where: { HebrewText.sameScalars($0, text) }) { result.append(text) }
        }
        func bases(in entries: [DictionaryEntry], where accept: (Namespace) -> Bool) {
            for entry in entries where accept(entry.namespace) && HebrewText.sameScalars(key(entry).baseName, name) {
                add(value(entry).baseName)
            }
        }
        switch role {
        case .attribute, .macro:
            bases(in: special) { $0 == MacroSelectorDictionary.macroNamespace }
        case .module:
            bases(in: special) { $0 == BibliotekDictionary.moduleNamespace }
        case .argumentLabel:
            for entry in declarations {
                guard let keys = key(entry).argumentLabels, let values = value(entry).argumentLabels,
                    keys.count == values.count
                else { continue }
                for (index, label) in keys.enumerated() where HebrewText.sameScalars(label, name) {
                    add(values[index])
                }
            }
        default:
            if inSelector {
                bases(in: special) { $0.path.hasPrefix("#selector") }
                if !result.isEmpty { return result }
            }
            bases(in: declarations) { _ in true }
        }
        return result
    }
}

// MARK: The syntax tree

enum ABSyntax {

    /// True if `node` is inside the parentheses of a `#selector(…)` expression.
    static func isInSelector(_ node: Syntax) -> Bool {
        var current = node.parent
        while let parent = current {
            if let macro = parent.as(MacroExpansionExprSyntax.self), macro.macroName.text == "selector" { return true }
            current = parent.parent
        }
        return false
    }

    /// The identifier tokens that name the enclosing type declarations and extended types of
    /// `node`, outermost first: one list of tokens per level (a member type `A.B` in an
    /// extension gives two tokens on one level). Generic arguments are left out.
    static func enclosingTypeNameTokens(of node: Syntax) -> [[TokenSyntax]] {
        var levels: [[TokenSyntax]] = []
        var current = node.parent
        while let parent = current {
            if let decl = parent.as(StructDeclSyntax.self) {
                levels.append([decl.name])
            } else if let decl = parent.as(ClassDeclSyntax.self) {
                levels.append([decl.name])
            } else if let decl = parent.as(EnumDeclSyntax.self) {
                levels.append([decl.name])
            } else if let decl = parent.as(ActorDeclSyntax.self) {
                levels.append([decl.name])
            } else if let decl = parent.as(ProtocolDeclSyntax.self) {
                levels.append([decl.name])
            } else if let decl = parent.as(ExtensionDeclSyntax.self) {
                levels.append(typeNameTokens(decl.extendedType))
            }
            current = parent.parent
        }
        return levels.reversed()
    }

    /// `A` → [A]; `A.B` → [A, B]; `A<T>` → [A]; anything else → [].
    static func typeNameTokens(_ type: TypeSyntax) -> [TokenSyntax] {
        if let identifier = type.as(IdentifierTypeSyntax.self) { return [identifier.name] }
        if let member = type.as(MemberTypeSyntax.self) { return typeNameTokens(member.baseType) + [member.name] }
        return []
    }

    /// True if `node` is inside a function, initializer, accessor or closure body (a local).
    static func isLocal(_ node: Syntax) -> Bool {
        var current = node.parent
        while let parent = current {
            if parent.is(CodeBlockSyntax.self) || parent.is(ClosureExprSyntax.self) || parent.is(AccessorBlockSyntax.self) {
                return true
            }
            if parent.is(MemberBlockSyntax.self) || parent.is(SourceFileSyntax.self) { return false }
            current = parent.parent
        }
        return false
    }

    /// A declaration whose name dictionary 3 can record (AB §5.2): a function, initializer or
    /// subscript with its parameters' first names; a type; a property (a variable that is not a
    /// local); an enum case with its associated values' labels.
    struct Declaration {
        /// Nil for `init` and `subscript` (the base is a keyword).
        var base: TokenSyntax?
        /// `init` or `subscript` when `base` is nil.
        var keywordBase: String?
        /// One per parameter: its first name token, or nil for `_` or no label.
        var labels: [TokenSyntax?]?
        var node: Syntax
    }

    static func declarations(in tree: SourceFileSyntax) -> [Declaration] {
        final class Visitor: SyntaxVisitor {
            var result: [Declaration] = []

            func labels(_ parameters: FunctionParameterListSyntax) -> [TokenSyntax?] {
                parameters.map { parameter in
                    if case .wildcard = parameter.firstName.tokenKind { return nil }
                    return parameter.firstName
                }
            }

            override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
                result.append(
                    Declaration(
                        base: node.name, keywordBase: nil, labels: labels(node.signature.parameterClause.parameters),
                        node: Syntax(node)))
                return .visitChildren
            }
            override func visit(_ node: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
                result.append(
                    Declaration(
                        base: nil, keywordBase: "init", labels: labels(node.signature.parameterClause.parameters),
                        node: Syntax(node)))
                return .visitChildren
            }
            override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind { type(node.name, node) }
            override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind { type(node.name, node) }
            override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind { type(node.name, node) }
            override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind { type(node.name, node) }
            override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind { type(node.name, node) }
            override func visit(_ node: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind { type(node.name, node) }

            private func type(_ name: TokenSyntax, _ node: some SyntaxProtocol) -> SyntaxVisitorContinueKind {
                if case .identifier = name.tokenKind {
                    result.append(Declaration(base: name, keywordBase: nil, labels: nil, node: Syntax(node)))
                }
                return .visitChildren
            }

            override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
                guard !ABSyntax.isLocal(Syntax(node)) else { return .visitChildren }
                for binding in node.bindings {
                    if let pattern = binding.pattern.as(IdentifierPatternSyntax.self) {
                        result.append(Declaration(base: pattern.identifier, keywordBase: nil, labels: nil, node: Syntax(node)))
                    }
                }
                return .visitChildren
            }

            override func visit(_ node: EnumCaseElementSyntax) -> SyntaxVisitorContinueKind {
                var labels: [TokenSyntax?]?
                if let clause = node.parameterClause {
                    labels = clause.parameters.map { parameter in
                        guard let first = parameter.firstName else { return nil }
                        if case .wildcard = first.tokenKind { return nil }
                        return first
                    }
                }
                result.append(Declaration(base: node.name, keywordBase: nil, labels: labels, node: Syntax(node)))
                return .visitChildren
            }
        }
        let visitor = Visitor(viewMode: .sourceAccurate)
        visitor.walk(tree)
        return visitor.result
    }
}

/// The English readings of Yiddish words, as B→A reads names (AB §6.2 step 2), shared with A→B's
/// check of which declarations need a dictionary-3 entry (AB §5.2), so both agree.
///
/// - Words are keyed in the spelling `fmt` gives them (normalized, recorded variants rewritten),
///   because B→A reads a formatted file (task 0052).
/// - A reading from a `keyword: true` entry is used only when the word has no other reading: a
///   Swift keyword spelling is never a plain name in Mode A, so where a word is both a name word
///   and a keyword's word, a name means the name word. (With the table built from the same
///   lexicon, the lexer turns that keyword's word into the keyword before names are read.)
struct ABWords {
    private let readings: [[Unicode.Scalar]: [LexiconEntry]]

    init(lexicon: Lexicon, spellings: SpellingTable) {
        var readings: [[Unicode.Scalar]: [LexiconEntry]] = [:]
        for entry in lexicon.entries where entry.english != nil {
            readings[Array(ABEntryIndex.formatted(entry.yiddish, spellings: spellings).unicodeScalars), default: []]
                .append(entry)
        }
        for (word, entries) in readings where entries.contains(where: \.keyword) && entries.contains(where: { !$0.keyword }) {
            readings[word] = entries.filter { !$0.keyword }
        }
        self.readings = readings
    }

    func entries(_ word: String) -> [LexiconEntry] { readings[Array(word.unicodeScalars)] ?? [] }

    /// `NameConverter.toEnglish` over these readings.
    func toEnglish(_ name: String) -> NameConversion {
        NameConversionAlgorithm.toEnglish(name) { entries($0) }
    }

    /// The same, with the first English reading of every ambiguous word (lexicon order).
    func firstReadings(_ name: String) -> String {
        NameConversionAlgorithm.toEnglish(name) { word in entries(word).first.map { [$0] } ?? [] }.text
    }
}
