// Internal: writing Mode C token by token, with the source map (docs/b-to-c.md §2, §3, §5), and
// the rules that need the syntax tree: module names (§3.3) and fallbacks (§3.2, §4.2).
// swift-syntax types never appear in the public API.

import SwiftParser
import SwiftSyntax

enum ModeCWriter {

    static func write(_ lexed: LexedModeB, gikhPath: String, dictionaries: ModeCDictionaries) -> ModeCFile {
        let tree = Parser.parse(source: lexed.output)
        let parsed = ModeBRoles.parse(lexed, tree: tree)
        let tokens = lexed.tokens
        let file = ModeCRuleFile(tree: tree, tokens: tokens, names: parsed.names)
        let requirements = RequirementIndex(dictionaries: dictionaries)

        // The rules, in order of precedence (docs/b-to-c.md §4.12): a word token is rewritten by
        // the first rule that claims it, except that dictionary 5's macros beat the fallback table.
        var plan = ModeCPlan()
        // §3.3 rule 2a: the Swift group's wrapper module is imported implicitly wherever the
        // library is linked, so its qualifier needs no `import` (D-0080 item 3).
        let implicitModule = dictionaries.bibliotek?.modules.first { $0.english == "Swift" }
            .map { Array($0.yiddish.unicodeScalars) }
        plan.rewrites = TreeRules.rewrites(
            file: file, fallbacks: dictionaries.fallbacks, requirements: requirements, implicitModule: implicitModule,
            ownTypes: file.declaredTypes.union(dictionaries.targetFacts.declaredNameSet)
        )
        .merging(Dictionary5Rules.rewrites(tree: tree, tokens: tokens, names: parsed.names, dictionaries: dictionaries)) {
            _, dictionary5 in dictionary5
        }
        plan.merge(FallbackContextRules.plan(tree: tree, tokens: tokens, names: parsed.names, dictionaries: dictionaries))
        let implicit = ImplicitNames(dictionaries.macros)
        plan.merge(
            RequirementRules.plan(file: file, index: requirements, facts: dictionaries.targetFacts, implicit: implicit))
        plan.merge(BuiltinRules.plan(file: file, dictionaries: dictionaries, implicit: implicit))
        plan.merge(KeyPathRules.plan(file: file, dictionaries: dictionaries))
        plan.merge(UnwrappedLabelRules.plan(file: file, dictionaries: dictionaries))
        // Task 0214 (§4.19): last, because its inserted texts copy what the other rules wrote. Its
        // insertions go after any other rule's at the same token.
        let models = ModelRules.plan(file: file, dictionaries: dictionaries, current: plan)
        plan.rewrites.merge(models.rewrites) { earlier, _ in earlier }
        plan.after.merge(models.after) { earlier, later in earlier + later }

        var namesByOffset: [Int: NameUse] = [:]
        for name in parsed.names { namesByOffset[name.range.start.offset] = name }
        let keywordOffsets = Set(parsed.keywords.map(\.range.start.offset))

        var text = BToC.sourceLocationDirective(gikhPath: gikhPath)
        var entries: [SourceMapEntry] = []
        var uses: [FallbackUse] = []
        var keyPathWrappers: [KeyPathWrapperUse] = []
        var position = ModeCPosition(line: 1 + BToC.headerLineCount, column: 1)

        /// Writes `output`; with a `kind`, as one map entry at the Mode B position `at`.
        func emit(_ output: String, kind: SourceMapEntryKind?, at: TextPosition, gikhText: String) {
            if let kind {
                entries.append(
                    SourceMapEntry(
                        kind: kind, swiftLine: position.line, swiftColumn: position.column,
                        gikhLine: at.line, gikhColumn: at.column, swiftText: output, gikhText: gikhText))
            }
            text += output
            position.advance(over: output)
        }
        /// An inserted token: an entry with an empty `gikhText` (§5.1a).
        func insert(_ insertion: ModeCPlan.Insertion, at: TextPosition, before name: String) {
            emit(insertion.leading, kind: nil, at: at, gikhText: "")
            emit(insertion.text, kind: insertion.kind, at: at, gikhText: "")
            if insertion.kind == .fallback {
                uses.append(
                    FallbackUse(
                        line: at.line, column: at.column, fallbackClass: insertion.fallbackClass, task: insertion.task,
                        english: insertion.text, yiddish: name))
            }
            // The English names inside an inserted text of several tokens (task 0214: a model's
            // forwarder and alias), one report row each.
            for report in insertion.reports {
                uses.append(
                    FallbackUse(
                        line: at.line, column: at.column, fallbackClass: report.fallbackClass, task: report.task,
                        english: report.english, yiddish: report.yiddish))
            }
            emit(insertion.trailing, kind: nil, at: at, gikhText: "")
        }

        var rendered: [Int: String] = [:]
        /// The twin's text: the signature as written in Mode C with the entry labels in English,
        /// on one line, and a body that forwards to the declaration.
        func twinText(_ twin: ModeCPlan.Twin) -> String {
            if twin.cannotForward {
                return "#error(\"gikh: this initializer has a variadic parameter and an argument label of a variadic initializer of the library; Gikh cannot write its English-labelled twin: give it another label or make it a static factory\")"
            }
            var replace: [Int: String] = [:]
            var arguments: [String] = []
            for p in twin.parameters {
                if let label = p.label, let english = p.english {
                    replace[label] = p.hasSecondName ? english : english + " " + (rendered[label] ?? "")
                }
                if let unnamed = p.unnamed {
                    replace[unnamed] = p.hasSecondName ? p.generated : "_ " + p.generated
                }
                var value = p.name.flatMap { rendered[$0] } ?? p.generated
                if p.isInout { value = "&" + value }
                if p.attributeNames.contains(where: { rendered[$0] == "autoclosure" }) { value = (p.autoclosureThrows ? "try " : "") + (p.autoclosureAsync ? "await " : "") + value + "()" }
                if p.isPack { value = "repeat each " + value }
                arguments.append((p.label.flatMap { rendered[$0] }.map { $0 + ": " } ?? "") + value)
            }
            var signature = ""
            for i in twin.start..<twin.bodyOpen {
                switch tokens[i].kind {
                case .marker: continue
                case .whitespace, .newline, .lineComment, .blockComment:
                    if !signature.hasSuffix(" ") { signature += " " }
                default: signature += replace[i] ?? rendered[i] ?? ""
                }
            }
            if !signature.hasSuffix(" ") { signature += " " }
            return signature + "{ " + (twin.isThrowing ? "try " : "") + (twin.isAsync ? "await " : "") + "self.init("
                + arguments.joined(separator: ", ") + ") }"
        }

        for (index, token) in tokens.enumerated() {
            if token.kind == .marker { continue }
            for insertion in plan.before[index] ?? [] { insert(insertion, at: token.range.start, before: token.text) }
            let output: String
            let kind: SourceMapEntryKind?
            switch token.kind {
            case .marker:
                continue
            case .whitespace, .newline:
                output = token.output
                kind = nil
            case .poundKeyword:
                output = token.output
                kind = .keyword
            case .word:
                (output, kind) = word(
                    token, rewrite: plan.rewrites[index], name: namesByOffset[token.range.start.offset],
                    isKeywordUse: keywordOffsets.contains(token.range.start.offset))
                if kind == .fallback, let rewrite = plan.rewrites[index] {
                    uses.append(
                        FallbackUse(
                            line: token.range.start.line, column: token.range.start.column,
                            fallbackClass: rewrite.fallbackClass, task: rewrite.task, english: output, yiddish: token.text))
                }
                if plan.rewrites[index] == nil, let limit = plan.keyPathWrappers[index] {
                    keyPathWrappers.append(
                        KeyPathWrapperUse(
                            line: token.range.start.line, column: token.range.start.column, reason: limit.reason,
                            english: limit.english, yiddish: token.text))
                }
            default:
                output = token.output
                kind = .text
            }
            emit(output, kind: kind, at: token.range.start, gikhText: token.text)
            rendered[index] = output
            if let twin = plan.twins[index] {
                insert(
                    ModeCPlan.Insertion(
                        leading: "; ", text: twinText(twin), kind: .fallback, fallbackClass: FallbackClass.variadic.rawValue,
                        task: twin.task),
                    at: token.range.end, before: "")
            }
            for insertion in plan.after[index] ?? [] { insert(insertion, at: token.range.end, before: "") }
        }
        return ModeCFile(
            text: text, sourceMap: SourceMap(gikhPath: gikhPath, entries: entries), fallbacks: uses,
            keyPathWrappers: keyPathWrappers)
    }

    /// A `word` token's Mode C text and map kind (docs/b-to-c.md §3, table).
    private static func word(
        _ token: ModeBToken, rewrite: TreeRules.Rewrite?, name: NameUse?, isKeywordUse: Bool
    ) -> (String, SourceMapEntryKind) {
        if let rewrite { return (rewrite.text, rewrite.kind) }
        if let name {
            // §3.4: `Type` and `Protocol` after a dot are the metatype keywords.
            if name.role == .member, let english = name.keywordSpelling, english == "Type" || english == "Protocol" {
                return (english, .keyword)
            }
            return (token.text, .name)
        }
        if isKeywordUse, let english = token.keywordSpelling { return (english, .keyword) }
        return (token.text, .name)
    }
}

/// A position in a Mode C text: 1-based line, 1-based column in UTF-8 bytes. Line ends as in
/// ``TextPosition``: `\n`, `\r\n` (one line end) and a lone `\r`.
struct ModeCPosition: Comparable {
    var line: Int
    var column: Int
    /// The last scalar walked was `\r`, so a `\n` now ends no further line.
    private var afterCarriageReturn = false

    init(line: Int, column: Int) {
        self.line = line
        self.column = column
    }

    mutating func advance(over scalar: Unicode.Scalar, unitsPerScalar: (Unicode.Scalar) -> Int) {
        switch scalar {
        case "\r":
            line += 1
            column = 1
            afterCarriageReturn = true
        case "\n":
            if !afterCarriageReturn {
                line += 1
                column = 1
            }
            afterCarriageReturn = false
        default:
            column += unitsPerScalar(scalar)
            afterCarriageReturn = false
        }
    }

    /// Advances over `text`, counting columns in UTF-8 bytes.
    mutating func advance(over text: String) {
        for scalar in text.unicodeScalars { advance(over: scalar, unitsPerScalar: ModeCPosition.utf8Count) }
    }

    static func utf8Count(_ scalar: Unicode.Scalar) -> Int { UTF8.width(scalar) }

    static func scalarCount(_ scalar: Unicode.Scalar) -> Int { 1 }

    static func < (a: ModeCPosition, b: ModeCPosition) -> Bool {
        (a.line, a.column) < (b.line, b.column)
    }

    static func == (a: ModeCPosition, b: ModeCPosition) -> Bool {
        a.line == b.line && a.column == b.column
    }
}

/// The B→C rules that read the syntax tree of the parse text.
enum TreeRules {

    struct Rewrite {
        var text: String
        var kind: SourceMapEntryKind
        /// For a `fallback` rewrite: the class and the task of the fallback report (§4.11).
        var fallbackClass = ""
        var task = ""
    }

    /// The word tokens (by index in `tokens`) written as a compiled module name (§3.3) or an
    /// English fallback (§4.2). `ownTypes`: the types the file declares and every name the target
    /// declares; a protocol among them is the program's own.
    static func rewrites(
        file: ModeCRuleFile, fallbacks: FallbackTable, requirements: RequirementIndex, implicitModule: [Unicode.Scalar]?,
        ownTypes: Set<[Unicode.Scalar]>
    ) -> [Int: Rewrite] {
        let tree = file.tree
        let context = Context(tokens: file.tokens, wordAtOutputStart: file.wordAtOutputStart)

        let imports = ImportVisitor(context: context)
        imports.walk(tree)
        if let implicitModule { imports.modules.insert(implicitModule) }
        let rules = RuleVisitor(
            context: context, imports: imports, fallbacks: fallbacks.entries, ownTypes: ownTypes,
            requirements: requirements)
        rules.walk(tree)
        return rules.rewrites.merging(imports.rewrites) { rule, _ in rule }
    }

    fileprivate struct Context {
        let tokens: [ModeBToken]
        let wordAtOutputStart: [Int: Int]

        /// The index of the lexer word that produced `token`, if any.
        func index(of token: TokenSyntax) -> Int? {
            wordAtOutputStart[token.positionAfterSkippingLeadingTrivia.utf8Offset]
        }

        /// A module rewrite for `token` if its compiled name differs from its Mode B text.
        func moduleRewrite(_ token: TokenSyntax) -> (Int, Rewrite)? {
            guard let index = index(of: token) else { return nil }
            let modeB = tokens[index].text
            let compiled = ModuleName.compiled(modeB)
            guard !HebrewText.sameScalars(compiled, modeB) else { return nil }
            return (index, Rewrite(text: compiled, kind: .module))
        }
    }

    /// §3.3 rule 1: the first path component of every `import`.
    private final class ImportVisitor: SyntaxVisitor {
        let context: Context
        /// The Mode B texts of the imported modules, as exact scalars.
        var modules: Set<[Unicode.Scalar]> = []
        var rewrites: [Int: Rewrite] = [:]

        init(context: Context) {
            self.context = context
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
            if let first = node.path.first, let index = context.index(of: first.name) {
                modules.insert(Array(context.tokens[index].text.unicodeScalars))
                if let (index, rewrite) = context.moduleRewrite(first.name) { rewrites[index] = rewrite }
            }
            return .skipChildren
        }
    }

    /// §3.3 rule 2 (qualifications by an imported module) and §4.2 (fallbacks).
    private final class RuleVisitor: SyntaxVisitor {
        let context: Context
        let modules: Set<[Unicode.Scalar]>
        let fallbacks: [FallbackEntry]
        let ownTypes: Set<[Unicode.Scalar]>
        let requirements: RequirementIndex
        var rewrites: [Int: Rewrite] = [:]

        init(
            context: Context, imports: ImportVisitor, fallbacks: [FallbackEntry], ownTypes: Set<[Unicode.Scalar]>,
            requirements: RequirementIndex
        ) {
            self.context = context
            self.modules = imports.modules
            self.fallbacks = fallbacks
            self.ownTypes = ownTypes
            self.requirements = requirements
            super.init(viewMode: .sourceAccurate)
        }

        private func modeBScalars(_ token: TokenSyntax) -> [Unicode.Scalar]? {
            context.index(of: token).map { Array(context.tokens[$0].text.unicodeScalars) }
        }

        private func qualify(_ token: TokenSyntax) {
            guard let text = modeBScalars(token), modules.contains(text),
                let (index, rewrite) = context.moduleRewrite(token)
            else { return }
            rewrites[index] = rewrite
        }

        override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
            if let base = node.base?.as(DeclReferenceExprSyntax.self), base.argumentNames == nil {
                qualify(base.baseName)
            }
            return .visitChildren
        }

        override func visit(_ node: MemberTypeSyntax) -> SyntaxVisitorContinueKind {
            if let base = node.baseType.as(IdentifierTypeSyntax.self), base.genericArgumentClause == nil {
                qualify(base.name)
            }
            return .visitChildren
        }

        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            conformance(node.inheritanceClause, node.memberBlock)
            return .visitChildren
        }

        override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
            conformance(node.inheritanceClause, node.memberBlock)
            return .visitChildren
        }

        override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
            conformance(node.inheritanceClause, node.memberBlock)
            return .visitChildren
        }

        override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
            conformance(node.inheritanceClause, node.memberBlock)
            return .visitChildren
        }

        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            conformance(node.inheritanceClause, node.memberBlock)
            return .visitChildren
        }

        /// §4.2: the entries for the protocols this declaration lists (in inheritance-clause
        /// order, then table order), applied to the members declared directly in its block. Not
        /// the entries dictionary 2 decides by whole signature (§4.8).
        private func conformance(_ clause: InheritanceClauseSyntax?, _ block: MemberBlockSyntax) {
            guard let clause else { return }
            var entries: [FallbackEntry] = []
            for inherited in clause.inheritedTypes {
                let nameToken: TokenSyntax
                if let identifier = inherited.type.as(IdentifierTypeSyntax.self) {
                    nameToken = identifier.name
                } else if let member = inherited.type.as(MemberTypeSyntax.self) {
                    nameToken = member.name
                } else {
                    continue
                }
                guard let name = modeBScalars(nameToken) else { continue }
                entries += requirements.tableEntries(fallbacks, forProtocol: name, declaredTypes: ownTypes)
            }
            if !entries.isEmpty { rename(in: block.members, entries) }
        }

        private func rename(in members: MemberBlockItemListSyntax, _ entries: [FallbackEntry]) {
            for item in members {
                var names: [TokenSyntax] = []
                if let variable = item.decl.as(VariableDeclSyntax.self) {
                    for binding in variable.bindings {
                        if let pattern = binding.pattern.as(IdentifierPatternSyntax.self) {
                            names.append(pattern.identifier)
                        }
                    }
                } else if let function = item.decl.as(FunctionDeclSyntax.self) {
                    names.append(function.name)
                } else if let ifConfig = item.decl.as(IfConfigDeclSyntax.self) {
                    for clause in ifConfig.clauses {
                        if case .decls(let decls)? = clause.elements { rename(in: decls, entries) }
                    }
                }
                for token in names {
                    guard let index = context.index(of: token),
                        let entry = entries.first(where: {
                            HebrewText.sameScalars($0.member, context.tokens[index].text)
                        })
                    else { continue }
                    rewrites[index] = Rewrite(
                        text: entry.englishMember, kind: .fallback, fallbackClass: "requirement", task: entry.task)
                }
            }
        }
    }
}

/// One file as the B→C rules read it: the tree of the parse text, the lexer's tokens, and what the
/// file declares.
struct ModeCRuleFile {
    typealias Scalars = [Unicode.Scalar]

    let tree: SourceFileSyntax
    let tokens: [ModeBToken]
    /// A word token's index by the UTF-8 offset of its output in the parse text.
    let wordAtOutputStart: [Int: Int]
    /// Every name the file declares, as Mode B scalars.
    let declared: Set<Scalars>
    /// The types the file declares (also generic parameters and associated types).
    let declaredTypes: Set<Scalars>

    init(tree: SourceFileSyntax, tokens: [ModeBToken], names: [NameUse]) {
        self.tree = tree
        self.tokens = tokens
        var words: [Int: Int] = [:]
        for (index, token) in tokens.enumerated() where token.kind == .word {
            words[token.outputUTF8Range.lowerBound] = index
        }
        wordAtOutputStart = words
        let declarations = names.filter { $0.occurrence == .declaration }
        declared = Set(declarations.map { Array($0.text.unicodeScalars) })
        declaredTypes = Set(declarations.filter { $0.role == .type }.map { Array($0.text.unicodeScalars) })
    }

    /// The index of the lexer word that produced `token`, if any.
    func index(of token: TokenSyntax) -> Int? {
        wordAtOutputStart[token.positionAfterSkippingLeadingTrivia.utf8Offset]
    }

    /// The Mode B text of `token`, when a lexer word produced it.
    func modeB(_ token: TokenSyntax) -> String? { index(of: token).map { tokens[$0].text } }

    func scalars(_ token: TokenSyntax) -> Scalars? { modeB(token).map { Array($0.unicodeScalars) } }

    /// The token's name as scalars: its Mode B text, or the parse text where no lexer word
    /// produced it (inside a string interpolation).
    func name(_ token: TokenSyntax) -> Scalars { scalars(token) ?? Array(token.text.unicodeScalars) }
}

/// What the rules decided for one file: word tokens to rewrite and tokens to insert.
struct ModeCPlan {

    /// A token B→C inserts (docs/b-to-c.md §5.1a). `leading` and `trailing` are the spaces written
    /// beside it, outside its map entry.
    struct Insertion {
        var leading = ""
        var text: String
        var kind: SourceMapEntryKind
        var trailing = ""
        var fallbackClass = ""
        var task = ""
        /// The English names written inside `text` (an inserted text of several tokens, task 0214),
        /// each reported with the Yiddish name it stands for, its class and its task.
        var reports: [Report] = []

        struct Report {
            var english: String
            var yiddish: String
            var fallbackClass: String
            var task: String
        }
    }

    /// Word token index → its rewrite.
    var rewrites: [Int: TreeRules.Rewrite] = [:]
    /// Token index → the tokens inserted directly before it.
    var before: [Int: [Insertion]] = [:]
    /// Token index → the tokens inserted directly after it.
    var after: [Int: [Insertion]] = [:]
    /// Word token index → why a key-path component that dictionary 2 has as a `var` stays Yiddish
    /// (docs/b-to-c.md §4.17a); reported only when no rule rewrites the token.
    var keyPathWrappers: [Int: (reason: String, english: [String])] = [:]

    /// Token index of an initializer's closing brace → the English-labelled twin written after it
    /// (task 0183, prototype).
    var twins: [Int: Twin] = [:]

    struct Twin {
        struct Parameter {
            /// Token index of the first name when it is a label (not `_`).
            var label: Int?
            /// The English label, when the first name is a label of a variadic initializer entry.
            var english: String?
            var hasSecondName = false
            /// Token index of the internal name.
            var name: Int?
            /// Token index of a `_` that stands where the internal name would; `generated` replaces it.
            var unnamed: Int?
            var generated = ""
            var isInout = false
            /// Token indexes of the attribute names of the parameter's type (`autoclosure` is read from the Mode C text).
            var attributeNames: [Int] = []
            var autoclosureThrows = false
            var autoclosureAsync = false
            var isPack = false
        }
        /// First token of the declaration (attributes and modifiers included); the body's `{`.
        var start: Int
        var bodyOpen: Int
        var parameters: [Parameter] = []
        var isThrowing = false
        var isAsync = false
        /// An own variadic parameter: Swift cannot forward it.
        var cannotForward = false
        var task = ""
    }

    /// Adds `other`; a token an earlier rule rewrote or inserted at keeps the earlier rule's.
    mutating func merge(_ other: ModeCPlan) {
        rewrites.merge(other.rewrites) { earlier, _ in earlier }
        before.merge(other.before) { earlier, _ in earlier }
        after.merge(other.after) { earlier, _ in earlier }
        keyPathWrappers.merge(other.keyPathWrappers) { earlier, _ in earlier }
        twins.merge(other.twins) { earlier, _ in earlier }
    }

    mutating func rewrite(_ index: Int, to english: String, in file: ModeCRuleFile, fallbackClass: String, task: String) {
        guard !HebrewText.sameScalars(file.tokens[index].text, english), rewrites[index] == nil else { return }
        rewrites[index] = TreeRules.Rewrite(text: english, kind: .fallback, fallbackClass: fallbackClass, task: task)
    }
}
