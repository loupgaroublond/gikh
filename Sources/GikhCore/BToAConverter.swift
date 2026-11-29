// Internal: B→A (docs/a-to-b.md §6). `fmt`, the Mode B parser, then every token as its parse-text
// output except names, which are written in English: dictionaries by Yiddish name, words, and for
// a Yiddish word with several English readings the signature group, dictionary 3 and the index.

import SwiftParser
import SwiftSyntax

enum BToAConverter {

    static func transpile(
        _ modeB: String, gikhPath: String, module: String, dictionaries: ABDictionaries, index: CompilerIndex?
    ) throws(ABError) -> BToAResult {
        // 1. Keyword-aware fmt (D-0051 item 3): a keyword's variant stays as written, so the lexer
        // reads it as the name the build compiles; it is reported, at its place in the input.
        let formatted: FormattedModeB
        let lexed: LexedModeB
        do {
            formatted = try ModeBFormatter.format(modeB, spellings: dictionaries.spellings, keywords: dictionaries.keywords)
            lexed = try ModeBLexer(keywords: dictionaries.keywords).lex(formatted.text)
        } catch {
            throw .modeB(error)
        }
        // 2. Parse (syntax errors do not stop B→A).
        let tree = Parser.parse(source: lexed.output)
        let parsed = ModeBRoles.parse(lexed, tree: tree)
        var converter = Converter(
            lexed: lexed, tree: tree, parsed: parsed, module: module, dictionaries: dictionaries)

        // The index, if its Mode C file and map cover this text exactly (§6.3 step 1).
        var warnings: [ABWarning] = []
        if let index {
            if let file = index.modeCFiles(forGikhPath: gikhPath).first(where: { converter.mapMatches($0.map) }) {
                converter.index = (index, file.swiftPath, file.map)
            } else {
                let start = TextPosition(offset: 0, utf8Offset: 0, line: 1, column: 1)
                warnings.append(ABWarning(kind: .indexNotUsable, position: start))
            }
        }
        // 3. Output.
        let text = converter.run()
        return BToAResult(
            text: text, warnings: warnings + converter.warnings, keywordVariants: formatted.keywordVariants)
    }

    /// A signature group (§6.2 step 3).
    struct Group {
        var isDeclaration: Bool
        /// Lexer token index of the base name; nil for `init`/`subscript` declarations.
        var base: Int?
        /// The base's bare Mode B text ("" for an initializer).
        var baseText: String
        /// Bare Mode B labels; `_` for none. Nil for a plain name (type, property, reference).
        var labels: [String]?
        /// Lexer token index of each label, parallel to `labels`.
        var labelTokens: [Int?]
        /// Positions in `labels` that are unlabeled trailing closures (they match any label).
        var trailingClosures: Set<Int>
        /// For a declaration: the namespace. For an initializer call `T(…)`: the English of `T`.
        var namespace: String?
        var initializerOf: String?

        var yiddish: Signature { Signature(baseName: baseText, argumentLabels: labels) }
    }

    struct Converter {
        let lexed: LexedModeB
        let tree: SourceFileSyntax
        let parsed: ParsedModeB
        let module: String
        let dictionaries: ABDictionaries
        let entries: ABEntryIndex
        let words: ABWords
        var index: (index: CompilerIndex, swiftPath: String, map: SourceMap)?

        var warnings: [ABWarning] = []
        private var wordAtOutputStart: [Int: Int] = [:]
        private var groups: [Group] = []
        private var groupOfToken: [Int: Int] = [:]
        private var resolved: [Int: (hit: DictionaryEntry?, candidates: [DictionaryEntry])] = [:]

        init(lexed: LexedModeB, tree: SourceFileSyntax, parsed: ParsedModeB, module: String, dictionaries: ABDictionaries) {
            self.lexed = lexed
            self.tree = tree
            self.parsed = parsed
            self.module = module
            self.dictionaries = dictionaries
            // Entries and words in keyword-aware fmt spelling, as the file was formatted (D-0051 item 4).
            let spelling = ABSpelling(spellings: dictionaries.spellings, keywords: dictionaries.keywords)
            self.entries = ABEntryIndex(dictionaries, respellings: [spelling.formatted, spelling.official])
            self.words = ABWords(lexicon: dictionaries.lexicon, spelling: spelling)
            for (i, token) in lexed.tokens.enumerated() where token.kind == .word {
                wordAtOutputStart[token.outputUTF8Range.lowerBound] = i
            }
            buildGroups()
        }

        func tokenIndex(_ token: TokenSyntax) -> Int? { wordAtOutputStart[token.positionAfterSkippingLeadingTrivia.utf8Offset] }

        func bare(_ i: Int) -> String { DecoratedName(lexed.tokens[i].text).bare }

        // MARK: The index's map (§6.3 step 1)

        /// Every word and `#` keyword token is at the position of a `keyword`, `name`, `fallback` or
        /// `module` entry with its text, one to one.
        func mapMatches(_ map: SourceMap) -> Bool {
            var tokens: [LineColumn: String] = [:]
            for token in lexed.tokens where token.kind == .word || token.kind == .poundKeyword {
                tokens[LineColumn(line: token.range.start.line, column: token.range.start.column)] = token.text
            }
            let mapped = map.entries.filter { $0.kind != .text }
            guard mapped.count == tokens.count else { return false }
            return mapped.allSatisfy { entry in
                guard let text = tokens[LineColumn(line: entry.gikhLine, column: entry.gikhColumn)] else { return false }
                return HebrewText.sameScalars(text, entry.gikhText)
            }
        }

        // MARK: Groups

        private mutating func buildGroups() {
            for declaration in ABSyntax.declarations(in: tree) {
                var base: Int?
                var baseText: String
                if let token = declaration.base {
                    guard let i = tokenIndex(token) else { continue }
                    base = i
                    baseText = bare(i)
                } else if declaration.keywordBase == "init" {
                    baseText = ""
                } else if let keyword = declaration.keywordBase, let word = dictionaries.keywords.yiddish(forEnglish: keyword) {
                    baseText = word
                } else {
                    continue
                }
                var labels: [String]?
                var labelTokens: [Int?] = []
                if let declared = declaration.labels {
                    labels = []
                    for token in declared {
                        if let token, let i = tokenIndex(token) {
                            labels!.append(bare(i))
                            labelTokens.append(i)
                        } else {
                            labels!.append("_")
                            labelTokens.append(nil)
                        }
                    }
                }
                groups.append(
                    Group(
                        isDeclaration: true, base: base, baseText: baseText, labels: labels, labelTokens: labelTokens,
                        trailingClosures: [], namespace: namespace(of: declaration.node), initializerOf: nil))
            }

            final class Visitor: SyntaxVisitor {
                var calls: [FunctionCallExprSyntax] = []
                var references: [DeclReferenceExprSyntax] = []
                override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                    calls.append(node)
                    return .visitChildren
                }
                override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
                    references.append(node)
                    return .visitChildren
                }
            }
            let visitor = Visitor(viewMode: .sourceAccurate)
            visitor.walk(tree)
            for call in visitor.calls {
                let callee: DeclReferenceExprSyntax?
                if let member = call.calledExpression.as(MemberAccessExprSyntax.self) {
                    callee = member.declName
                } else {
                    callee = call.calledExpression.as(DeclReferenceExprSyntax.self)
                }
                guard let callee, let base = tokenIndex(callee.baseName) else { continue }
                var labels: [String] = []
                var labelTokens: [Int?] = []
                var trailing: Set<Int> = []
                for argument in call.arguments {
                    if let label = argument.label, let i = tokenIndex(label) {
                        labels.append(bare(i))
                        labelTokens.append(i)
                    } else {
                        labels.append("_")
                        labelTokens.append(nil)
                    }
                }
                if call.trailingClosure != nil {
                    trailing.insert(labels.count)
                    labels.append("_")
                    labelTokens.append(nil)
                }
                for closure in call.additionalTrailingClosures {
                    if let i = tokenIndex(closure.label) {
                        labels.append(bare(i))
                        labelTokens.append(i)
                    }
                }
                // `T(…)` may be an initializer call: its labels may belong to `T.init`.
                let initializerOf: String? =
                    call.calledExpression.is(DeclReferenceExprSyntax.self) ? englishName(bare(base), role: .type) : nil
                groups.append(
                    Group(
                        isDeclaration: false, base: base, baseText: bare(base), labels: labels, labelTokens: labelTokens,
                        trailingClosures: trailing, namespace: nil, initializerOf: initializerOf))
            }
            // Function references `f(a:b:)` and plain references.
            for reference in visitor.references {
                guard let base = tokenIndex(reference.baseName) else { continue }
                var labels: [String]?
                var labelTokens: [Int?] = []
                if let arguments = reference.argumentNames {
                    labels = []
                    for argument in arguments.arguments {
                        if let i = tokenIndex(argument.name) {
                            labels!.append(bare(i))
                            labelTokens.append(i)
                        } else {
                            labels!.append("_")
                            labelTokens.append(nil)
                        }
                    }
                }
                groups.append(
                    Group(
                        isDeclaration: false, base: base, baseText: bare(base), labels: labels, labelTokens: labelTokens,
                        trailingClosures: [], namespace: nil, initializerOf: nil))
            }
            // A token belongs to the first group that names it.
            for (g, group) in groups.enumerated() {
                if let base = group.base, groupOfToken[base] == nil { groupOfToken[base] = g }
                for case let token? in group.labelTokens where groupOfToken[token] == nil { groupOfToken[token] = g }
            }
        }

        /// The namespace of a declaration (§4.3): the module and the English of the enclosing types.
        func namespace(of node: Syntax) -> String {
            let levels = ABSyntax.enclosingTypeNameTokens(of: node).map { level in
                level.map { token -> String in
                    guard let i = tokenIndex(token) else { return DecoratedName(token.text).bare }
                    return englishName(bare(i), role: .type)
                }.joined(separator: ".")
            }
            return ([module] + levels).joined(separator: ".")
        }

        /// The English of a bare Mode B name with no warning: dictionaries by name, words, first
        /// readings.
        func englishName(_ name: String, role: NameRole) -> String {
            let candidates = entries.candidates(for: name, role: role, inSelector: false, direction: .toEnglish)
            if candidates.count == 1 { return candidates[0] }
            let conversion = toEnglish(name)
            if conversion.issues.isEmpty { return conversion.text }
            return firstReadings(name)
        }

        func toEnglish(_ name: String) -> NameConversion { words.toEnglish(name) }

        func firstReadings(_ name: String) -> String { words.firstReadings(name) }

        /// Label alignment: positions in `declared` matched by `used` (first match, in order), or
        /// nil. An unlabeled trailing closure matches any label.
        static func align(_ used: [String], trailing: Set<Int>, to declared: [String]) -> [Int]? {
            var result: [Int] = []
            var j = 0
            for (k, label) in used.enumerated() {
                while j < declared.count, !(trailing.contains(k) || HebrewText.sameScalars(declared[j], label)) { j += 1 }
                if j == declared.count { return nil }
                result.append(j)
                j += 1
            }
            return result
        }

        private mutating func resolve(_ g: Int) -> (hit: DictionaryEntry?, candidates: [DictionaryEntry]) {
            if let r = resolved[g] { return r }
            let group = groups[g]
            var result: (hit: DictionaryEntry?, candidates: [DictionaryEntry]) = (nil, [])
            if group.isDeclaration {
                let signature = group.yiddish
                result.hit = entries.declarations.first {
                    $0.namespace.path == group.namespace && HebrewText.sameScalars($0.yiddish.text, signature.text)
                }
            } else {
                let labels = group.labels
                func matches(_ entry: DictionaryEntry) -> Bool {
                    guard let labels else { return true }
                    return Self.align(labels, trailing: group.trailingClosures, to: entry.yiddish.argumentLabels ?? []) != nil
                }
                var candidates = entries.declarations.filter {
                    HebrewText.sameScalars($0.yiddish.baseName, group.baseText) && matches($0)
                }
                if let type = group.initializerOf {
                    candidates += entries.declarations.filter {
                        $0.yiddish.baseName.isEmpty && $0.english.baseName == "init"
                            && $0.namespace.path.split(separator: ".").last.map(String.init) == type && matches($0)
                    }
                }
                result.candidates = candidates
                var english: [String] = []
                for candidate in candidates where !english.contains(candidate.english.text) {
                    english.append(candidate.english.text)
                }
                if english.count == 1 {
                    result.hit = candidates[0]
                } else if english.count > 1, let base = group.base, let namespaces = indexNamespaces(base: base) {
                    let chosen = namespaces.lazy.compactMap { ns in candidates.first { $0.namespace.path == ns } }.first
                    result.hit = chosen
                }
            }
            resolved[g] = result
            return result
        }

        /// The namespaces the index gives for the declaration the token at lexer index `base` refers
        /// to (§6.3 step 2): this module and the definition's unit module, each followed by the
        /// English of the definition's enclosing types. Nil when the index does not cover the spot.
        private func indexNamespaces(base: Int) -> [String]? {
            guard let (index, swiftPath, map) = index else { return nil }
            let start = lexed.tokens[base].range.start
            guard let entry = map.entries.first(where: { $0.gikhLine == start.line && $0.gikhColumn == start.column }),
                let occurrence = index.occurrence(file: swiftPath, line: entry.swiftLine, column: entry.swiftColumn),
                let definition = index.definition(usr: occurrence.usr)
            else { return nil }
            var chain: [String] = []
            var current = definition
            for _ in 0..<16 {
                guard let parent = current.childOf.first, let parentDefinition = index.definition(usr: parent) else { break }
                chain.append(englishName(DecoratedName(parentDefinition.name).bare, role: .type))
                current = parentDefinition
            }
            let path = chain.reversed().joined(separator: ".")
            func joined(_ head: String) -> String { path.isEmpty ? head : head + "." + path }
            return [joined(module), joined(definition.module)]
        }

        // MARK: Output

        mutating func run() -> String {
            var names: [Int: NameUse] = [:]
            for name in parsed.names { names[name.range.start.offset] = name }
            var output = ""
            for (i, token) in lexed.tokens.enumerated() {
                switch token.kind {
                case .marker:
                    continue
                case .word:
                    if let name = names[token.range.start.offset] {
                        output += english(of: name, token: i)
                    } else {
                        output += token.output
                    }
                default:
                    output += token.output
                }
            }
            return output
        }

        private mutating func english(of name: NameUse, token i: Int) -> String {
            let token = lexed.tokens[i]
            // A keyword-table word used as a name: the lexer's English (§4.2 step 4, §9 item 4).
            if name.keywordSpelling != nil { return token.output }
            let decorated = DecoratedName(token.text)
            if decorated.isAnonymousClosureParameter || decorated.bare.isEmpty { return token.output }
            let bare = decorated.bare
            let position = name.range.start

            // 1. Dictionaries by Yiddish name.
            let candidates = entries.candidates(
                for: bare, role: name.role, inSelector: false, direction: .toEnglish)
            if candidates.count == 1 { return decorated.written(candidates[0]) }

            // 2. Words.
            let conversion = toEnglish(bare)
            var ambiguous: [(word: String, readings: [String])] = []
            for issue in conversion.issues {
                switch issue {
                case .untranslated(let word):
                    warnings.append(ABWarning(kind: .untranslatedYiddish(word: word, name: bare), position: position))
                case .unsupportedName:
                    warnings.append(ABWarning(kind: .untranslatedYiddish(word: bare, name: bare), position: position))
                case .ambiguous(let word, let readings):
                    ambiguous.append((word, readings.compactMap(\.english)))
                }
            }
            if ambiguous.isEmpty { return decorated.written(conversion.text) }

            // 3. The signature group.
            if let g = groupOfToken[i] {
                let group = groups[g]
                let (hit, groupCandidates) = resolve(g)
                if let hit, let text = english(at: i, in: group, from: hit) { return decorated.written(text) }
                if !group.isDeclaration, let first = groupCandidates.first, let text = english(at: i, in: group, from: first) {
                    let listed = groupCandidates.map { "\($0.namespace.path).\($0.english.text)" }
                    for (word, _) in ambiguous {
                        warnings.append(
                            ABWarning(
                                kind: .ambiguousYiddish(word: word, name: group.yiddish.text, candidates: listed, wrote: text),
                                position: position))
                    }
                    return decorated.written(text)
                }
            }
            // A word in no group (or a group nothing settles): first readings.
            let text = firstReadings(bare)
            for (word, readings) in ambiguous {
                warnings.append(
                    ABWarning(kind: .ambiguousYiddish(word: word, name: bare, candidates: readings, wrote: text), position: position))
            }
            return decorated.written(text)
        }

        /// The English the entry gives the token at lexer index `i` of `group`: its base name, or the
        /// aligned label. Nil if the entry says nothing about this token.
        private func english(at i: Int, in group: Group, from entry: DictionaryEntry) -> String? {
            if group.base == i {
                return entry.english.baseName == "init" ? nil : entry.english.baseName
            }
            guard let k = group.labelTokens.firstIndex(of: i), let labels = group.labels,
                let positions = Self.align(labels, trailing: group.trailingClosures, to: entry.yiddish.argumentLabels ?? []),
                let english = entry.english.argumentLabels, positions[k] < english.count
            else { return nil }
            return english[positions[k]]
        }
    }
}
