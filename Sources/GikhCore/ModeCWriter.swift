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
        let rewrites = TreeRules.rewrites(tree: tree, tokens: tokens, fallbacks: dictionaries.fallbacks)
            .merging(
                Dictionary5Rules.rewrites(tree: tree, tokens: tokens, names: parsed.names, dictionaries: dictionaries)
            ) { _, dictionary5 in dictionary5 }
            .merging(
                FallbackContextRules.rewrites(tree: tree, tokens: tokens, names: parsed.names, dictionaries: dictionaries)
            ) { earlier, _ in earlier }

        var namesByOffset: [Int: NameUse] = [:]
        for name in parsed.names { namesByOffset[name.range.start.offset] = name }
        let keywordOffsets = Set(parsed.keywords.map(\.range.start.offset))

        var text = BToC.sourceLocationDirective(gikhPath: gikhPath)
        var entries: [SourceMapEntry] = []
        var position = ModeCPosition(line: 1 + BToC.headerLineCount, column: 1)

        for (index, token) in tokens.enumerated() {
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
                    token, rewrite: rewrites[index], name: namesByOffset[token.range.start.offset],
                    isKeywordUse: keywordOffsets.contains(token.range.start.offset))
            default:
                output = token.output
                kind = .text
            }
            if let kind {
                entries.append(
                    SourceMapEntry(
                        kind: kind, swiftLine: position.line, swiftColumn: position.column,
                        gikhLine: token.range.start.line, gikhColumn: token.range.start.column,
                        swiftText: output, gikhText: token.text))
            }
            text += output
            position.advance(over: output)
        }
        return ModeCFile(text: text, sourceMap: SourceMap(gikhPath: gikhPath, entries: entries))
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
    }

    /// The word tokens (by index in `tokens`) written as a compiled module name (§3.3) or an
    /// English fallback (§4.2).
    static func rewrites(tree: SourceFileSyntax, tokens: [ModeBToken], fallbacks: FallbackTable) -> [Int: Rewrite] {
        var wordAtOutputStart: [Int: Int] = [:]
        for (index, token) in tokens.enumerated() where token.kind == .word {
            wordAtOutputStart[token.outputUTF8Range.lowerBound] = index
        }
        let context = Context(tokens: tokens, wordAtOutputStart: wordAtOutputStart)

        let imports = ImportVisitor(context: context)
        imports.walk(tree)
        let rules = RuleVisitor(context: context, imports: imports, fallbacks: fallbacks.entries)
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
        var rewrites: [Int: Rewrite] = [:]

        init(context: Context, imports: ImportVisitor, fallbacks: [FallbackEntry]) {
            self.context = context
            self.modules = imports.modules
            self.fallbacks = fallbacks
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
        /// order, then table order), applied to the members declared directly in its block.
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
                entries += fallbacks.filter {
                    $0.kind == .requirement && $0.protocolName.unicodeScalars.elementsEqual(name)
                }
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
                    rewrites[index] = Rewrite(text: entry.englishMember, kind: .fallback)
                }
            }
        }
    }
}
