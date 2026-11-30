// Internal: B→C's three fallback contexts of dictionary 2 (docs/bibliotek-generator.md §10, §16.1
// item 4; D-0071 item 6; tasks 0093, 0094, 0095): `override`, `enum-case-pattern` and `variadic`.
// Each rewritten word token becomes one `fallback` source-map entry, so C→B restores it. The rules
// are stated in docs/b-to-c.md §4.7. swift-syntax types never appear in the public API.

import SwiftSyntax

enum FallbackContextRules {

    /// The rewrites of the three contexts in one file: word token index → English text.
    static func rewrites(
        tree: SourceFileSyntax, tokens: [ModeBToken], names: [NameUse], dictionaries: ModeCDictionaries
    ) -> [Int: TreeRules.Rewrite] {
        guard dictionaries.bibliotek != nil || !dictionaries.variadics.isEmpty else { return [:] }
        var wordAtOutputStart: [Int: Int] = [:]
        for (index, token) in tokens.enumerated() where token.kind == .word {
            wordAtOutputStart[token.outputUTF8Range.lowerBound] = index
        }
        let declared = Set(names.filter { $0.occurrence == .declaration }.map { Array($0.text.unicodeScalars) })
        let tables = Tables(dictionaries: dictionaries)

        let own = OwnDeclarations(tokens: tokens, wordAtOutputStart: wordAtOutputStart, tables: tables)
        own.walk(tree)
        let visitor = Visitor(
            tokens: tokens, wordAtOutputStart: wordAtOutputStart, tables: tables, own: own, declared: declared)
        visitor.walk(tree)
        return visitor.rewrites
    }

    typealias Scalars = [Unicode.Scalar]

    /// The manifest and the variadic table, indexed for the three rules.
    struct Tables {
        /// A Yiddish type name (`״בליק`) → the namespaces of the manifest types with that name.
        var typeNamespaces: [Scalars: [String]] = [:]
        /// A Yiddish module name (`״גיך`) → its English group name (`Swift`).
        var modules: [Scalars: String] = [:]
        /// The umbrella module's Yiddish name.
        var umbrella: Scalars = []
        /// Entries with the `override` context, by kind and Yiddish signature text.
        var overrides: [OverrideKey: [ManifestEntry]] = [:]
        /// Case entries with the `enum-case-pattern` context, by Yiddish base name.
        var cases: [Scalars: [ManifestEntry]] = [:]
        var variadics: [DictionaryEntry] = []

        struct OverrideKey: Hashable {
            var kind: DeclarationKind
            var signature: Scalars
        }

        init(dictionaries: ModeCDictionaries) {
            variadics = dictionaries.variadics
            guard let manifest = dictionaries.bibliotek else { return }
            umbrella = Array(manifest.umbrella.unicodeScalars)
            for module in manifest.modules {
                modules[Array(module.yiddish.unicodeScalars)] = module.english
            }
            for entry in manifest.entries {
                if entry.kind == .type, entry.yiddish.argumentLabels == nil {
                    typeNamespaces[Array(entry.yiddish.baseName.unicodeScalars), default: []]
                        .append(entry.namespace.path + "." + entry.english.baseName)
                }
                if entry.fallback.contains(.override) {
                    overrides[OverrideKey(kind: entry.kind, signature: Array(entry.yiddish.text.unicodeScalars)), default: []]
                        .append(entry)
                }
                if entry.kind == .enumCase, entry.fallback.contains(.enumCasePattern) {
                    cases[Array(entry.yiddish.baseName.unicodeScalars), default: []].append(entry)
                }
            }
        }

        /// The one namespace of the manifest type named `name`, if exactly one has that name.
        func uniqueTypeNamespace(_ name: Scalars) -> String? {
            guard let namespaces = typeNamespaces[name], namespaces.count == 1 else { return nil }
            return namespaces[0]
        }
    }

    /// A member declaration a rule may rename, with its Yiddish signature.
    struct MemberDeclaration {
        var kind: DeclarationKind
        /// `base(l1:l2:)` for a func, `(l1:)` for an init, the name for a var.
        var signature: Scalars
        /// The base name token (nil for an init).
        var name: TokenSyntax?
        /// Per parameter: the first name token (nil for `_`), whether it has a second name.
        var parameters: [(first: TokenSyntax?, hasSecondName: Bool)]
        /// Carries `override` (or, for an init, `required`).
        var overrides: Bool
    }

    /// The member declarations of a member block, also inside `#if` clauses at any depth.
    static func members(
        of block: MemberBlockSyntax, modeB: (TokenSyntax) -> String?
    ) -> [MemberDeclaration] {
        var result: [MemberDeclaration] = []
        func visit(_ items: MemberBlockItemListSyntax) {
            for item in items {
                if let ifConfig = item.decl.as(IfConfigDeclSyntax.self) {
                    for clause in ifConfig.clauses {
                        if case .decls(let decls)? = clause.elements { visit(decls) }
                    }
                } else {
                    result += declarations(item.decl, modeB: modeB)
                }
            }
        }
        visit(block.members)
        return result
    }

    private static func hasModifier(_ modifiers: DeclModifierListSyntax, _ keywords: [Keyword]) -> Bool {
        modifiers.contains { modifier in keywords.contains { modifier.name.tokenKind == .keyword($0) } }
    }

    private static func declarations(_ decl: DeclSyntax, modeB: (TokenSyntax) -> String?) -> [MemberDeclaration] {
        func parameters(_ clause: FunctionParameterClauseSyntax) -> (Scalars, [(TokenSyntax?, Bool)])? {
            var labels = ""
            var parameters: [(TokenSyntax?, Bool)] = []
            for parameter in clause.parameters {
                if parameter.firstName.tokenKind == .wildcard {
                    labels += "_:"
                    parameters.append((nil, parameter.secondName != nil))
                } else {
                    guard let text = modeB(parameter.firstName) else { return nil }
                    labels += text + ":"
                    parameters.append((parameter.firstName, parameter.secondName != nil))
                }
            }
            return (Array(("(" + labels + ")").unicodeScalars), parameters)
        }
        if let function = decl.as(FunctionDeclSyntax.self) {
            guard let base = modeB(function.name),
                let (labels, params) = parameters(function.signature.parameterClause)
            else { return [] }
            return [
                MemberDeclaration(
                    kind: .function, signature: Array(base.unicodeScalars) + labels, name: function.name,
                    parameters: params.map { (first: $0.0, hasSecondName: $0.1) },
                    overrides: hasModifier(function.modifiers, [.override]))
            ]
        }
        if let initializer = decl.as(InitializerDeclSyntax.self) {
            guard let (labels, params) = parameters(initializer.signature.parameterClause) else { return [] }
            return [
                MemberDeclaration(
                    kind: .initializer, signature: labels, name: nil,
                    parameters: params.map { (first: $0.0, hasSecondName: $0.1) },
                    overrides: hasModifier(initializer.modifiers, [.override, .required]))
            ]
        }
        if let variable = decl.as(VariableDeclSyntax.self) {
            let overrides = hasModifier(variable.modifiers, [.override])
            return variable.bindings.compactMap { binding in
                guard let pattern = binding.pattern.as(IdentifierPatternSyntax.self),
                    let text = modeB(pattern.identifier)
                else { return nil }
                return MemberDeclaration(
                    kind: .variable, signature: Array(text.unicodeScalars), name: pattern.identifier, parameters: [],
                    overrides: overrides)
            }
        }
        return []
    }

    /// What the file declares itself: member signatures without `override`/`required` (the
    /// `override` rule skips those) and enum case names (the `enum-case-pattern` rule skips those);
    /// and whether it imports a module that is not a ביבליאָטעק module (its names may be the
    /// file's unqualified variadic call, so the `variadic` rule skips those calls).
    private final class OwnDeclarations: SyntaxVisitor {
        let tokens: [ModeBToken]
        let wordAtOutputStart: [Int: Int]
        let tables: Tables
        var memberSignatures: Set<Tables.OverrideKey> = []
        var caseNames: Set<Scalars> = []
        var importsOtherModule = false

        init(tokens: [ModeBToken], wordAtOutputStart: [Int: Int], tables: Tables) {
            self.tokens = tokens
            self.wordAtOutputStart = wordAtOutputStart
            self.tables = tables
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
            if let first = node.path.first {
                let name = modeB(first.name).map { Array($0.unicodeScalars) } ?? Array(first.name.text.unicodeScalars)
                if tables.modules[name] == nil, name != tables.umbrella { importsOtherModule = true }
            }
            return .skipChildren
        }

        func modeB(_ token: TokenSyntax) -> String? {
            wordAtOutputStart[token.positionAfterSkippingLeadingTrivia.utf8Offset].map { tokens[$0].text }
        }

        override func visit(_ node: MemberBlockSyntax) -> SyntaxVisitorContinueKind {
            for member in FallbackContextRules.members(of: node, modeB: modeB) where !member.overrides {
                memberSignatures.insert(Tables.OverrideKey(kind: member.kind, signature: member.signature))
            }
            return .visitChildren
        }

        override func visit(_ node: EnumCaseElementSyntax) -> SyntaxVisitorContinueKind {
            if let text = modeB(node.name) { caseNames.insert(Array(text.unicodeScalars)) }
            return .visitChildren
        }
    }

    private final class Visitor: SyntaxVisitor {
        let tokens: [ModeBToken]
        let wordAtOutputStart: [Int: Int]
        let tables: Tables
        let own: OwnDeclarations
        /// Every name the file declares (for the `variadic` rule).
        let declared: Set<Scalars>
        var rewrites: [Int: TreeRules.Rewrite] = [:]

        init(
            tokens: [ModeBToken], wordAtOutputStart: [Int: Int], tables: Tables, own: OwnDeclarations,
            declared: Set<Scalars>
        ) {
            self.tokens = tokens
            self.wordAtOutputStart = wordAtOutputStart
            self.tables = tables
            self.own = own
            self.declared = declared
            super.init(viewMode: .sourceAccurate)
        }

        func modeB(_ token: TokenSyntax) -> String? {
            wordAtOutputStart[token.positionAfterSkippingLeadingTrivia.utf8Offset].map { tokens[$0].text }
        }

        func scalars(_ token: TokenSyntax) -> Scalars? { modeB(token).map { Array($0.unicodeScalars) } }

        /// Writes `english` for the word token, unless it already reads so.
        func rewrite(_ token: TokenSyntax, to english: String) {
            guard let i = wordAtOutputStart[token.positionAfterSkippingLeadingTrivia.utf8Offset],
                !HebrewText.sameScalars(tokens[i].text, english)
            else { return }
            rewrites[i] = TreeRules.Rewrite(text: english, kind: .fallback)
        }

        // MARK: override (task 0093)

        override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
            var namespace: String?
            if let first = node.inheritanceClause?.inheritedTypes.first,
                let name = first.type.as(IdentifierTypeSyntax.self)?.name, let text = scalars(name)
            {
                namespace = tables.uniqueTypeNamespace(text)
            }
            overrides(in: node.memberBlock, superclassNamespace: namespace)
            return .visitChildren
        }

        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            overrides(in: node.memberBlock, superclassNamespace: nil)
            return .visitChildren
        }

        private func overrides(in block: MemberBlockSyntax, superclassNamespace: String?) {
            guard !tables.overrides.isEmpty else { return }
            for member in FallbackContextRules.members(of: block, modeB: modeB) where member.overrides {
                let key = Tables.OverrideKey(kind: member.kind, signature: member.signature)
                guard !own.memberSignatures.contains(key), let candidates = tables.overrides[key],
                    let english = choose(candidates, superclassNamespace: superclassNamespace)
                else { continue }
                apply(english, to: member)
            }
        }

        /// The superclass's candidate, else the English signature all candidates share, else none.
        private func choose(_ candidates: [ManifestEntry], superclassNamespace: String?) -> Signature? {
            func shared(_ entries: [ManifestEntry]) -> Signature? {
                guard let first = entries.first,
                    entries.allSatisfy({ HebrewText.sameScalars($0.english.text, first.english.text) })
                else { return nil }
                return first.english
            }
            if let superclassNamespace {
                let inSuperclass = candidates.filter { HebrewText.sameScalars($0.namespace.path, superclassNamespace) }
                if !inSuperclass.isEmpty { return shared(inSuperclass) }
            }
            return shared(candidates)
        }

        private func apply(_ english: Signature, to member: MemberDeclaration) {
            var labelRewrites: [(TokenSyntax, String)] = []
            if member.kind != .variable {
                guard let labels = english.argumentLabels, labels.count == member.parameters.count else { return }
                for (parameter, label) in zip(member.parameters, labels) {
                    let yiddish = parameter.first.flatMap(modeB) ?? "_"
                    if HebrewText.sameScalars(yiddish, label) { continue }
                    // Writing the English label needs a separate internal name; `_` cannot become a
                    // word. Otherwise the whole declaration stays Yiddish and the compiler reports it.
                    guard let token = parameter.first, parameter.hasSecondName, label != "_" else { return }
                    labelRewrites.append((token, label))
                }
            }
            if let name = member.name { rewrite(name, to: english.baseName) }
            for (token, label) in labelRewrites { rewrite(token, to: label) }
        }

        // MARK: enum-case-pattern (task 0094)

        override func visit(_ node: SwitchCaseItemSyntax) -> SyntaxVisitorContinueKind {
            casePattern(node.pattern)
            return .visitChildren
        }

        override func visit(_ node: MatchingPatternConditionSyntax) -> SyntaxVisitorContinueKind {
            casePattern(node.pattern)
            return .visitChildren
        }

        override func visit(_ node: ForStmtSyntax) -> SyntaxVisitorContinueKind {
            if node.caseKeyword != nil { casePattern(node.pattern) }
            return .visitChildren
        }

        private func casePattern(_ pattern: PatternSyntax) {
            guard !tables.cases.isEmpty else { return }
            if let expression = pattern.as(ExpressionPatternSyntax.self) {
                caseExpression(expression.expression)
            } else if let binding = pattern.as(ValueBindingPatternSyntax.self) {
                casePattern(binding.pattern)
            } else if let tuple = pattern.as(TuplePatternSyntax.self) {
                for element in tuple.elements { casePattern(element.pattern) }
            }
        }

        private func caseExpression(_ expression: ExprSyntax) {
            if let access = expression.as(MemberAccessExprSyntax.self) {
                caseReference(access)
            } else if let call = expression.as(FunctionCallExprSyntax.self) {
                if let access = call.calledExpression.as(MemberAccessExprSyntax.self) { caseReference(access) }
                for argument in call.arguments { caseExpression(argument.expression) }
            } else if let tuple = expression.as(TupleExprSyntax.self) {
                for element in tuple.elements { caseExpression(element.expression) }
            } else if let pattern = expression.as(PatternExprSyntax.self) {
                casePattern(pattern.pattern)
            }
        }

        /// `.N` or `T.N`: the case's base name in English.
        private func caseReference(_ access: MemberAccessExprSyntax) {
            let token = access.declName.baseName
            guard let name = scalars(token), !own.caseNames.contains(name), var entries = tables.cases[name] else {
                return
            }
            if let base = access.base {
                guard let reference = base.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil,
                    let type = scalars(reference.baseName), let namespace = tables.uniqueTypeNamespace(type)
                else { return }
                entries = entries.filter { HebrewText.sameScalars($0.namespace.path, namespace) }
            }
            guard let first = entries.first,
                entries.allSatisfy({ HebrewText.sameScalars($0.english.baseName, first.english.baseName) })
            else { return }
            rewrite(token, to: first.english.baseName)
        }

        // MARK: variadic (task 0095)

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            guard !tables.variadics.isEmpty else { return .visitChildren }
            let nameToken: TokenSyntax
            /// Which entries the call can match: module-level ones (of one module, or of any).
            let moduleLevel: Bool
            var module: String?
            if let reference = node.calledExpression.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil {
                // A module the file imports from outside ביבליאָטעק may declare N itself.
                guard !own.importsOtherModule else { return .visitChildren }
                nameToken = reference.baseName
                moduleLevel = true
            } else if let access = node.calledExpression.as(MemberAccessExprSyntax.self), let base = access.base,
                access.declName.argumentNames == nil
            {
                nameToken = access.declName.baseName
                if let qualifier = base.as(DeclReferenceExprSyntax.self), let text = scalars(qualifier.baseName),
                    let english = tables.modules[text]
                {
                    // `״גיך.דרוקן(…)`: a module-qualified call.
                    moduleLevel = true
                    module = english
                } else {
                    moduleLevel = false
                }
            } else {
                return .visitChildren
            }
            guard let name = scalars(nameToken), !declared.contains(name) else { return .visitChildren }
            let labels: [TokenSyntax] = node.arguments.compactMap { $0.label }
            for entry in tables.variadics {
                let isModule = !entry.namespace.path.contains(".")
                guard isModule == moduleLevel, module == nil || entry.namespace.path == module!,
                    entry.yiddish.baseName.unicodeScalars.elementsEqual(name)
                else { continue }
                let yiddishLabels = entry.yiddish.argumentLabels ?? []
                let englishLabels = entry.english.argumentLabels ?? []
                var labelRewrites: [(TokenSyntax, String)] = []
                var matches = true
                for token in labels {
                    guard let text = modeB(token),
                        let index = yiddishLabels.firstIndex(where: { HebrewText.sameScalars($0, text) }),
                        index < englishLabels.count
                    else {
                        matches = false
                        break
                    }
                    labelRewrites.append((token, englishLabels[index]))
                }
                guard matches else { continue }
                rewrite(nameToken, to: entry.english.baseName)
                for (token, label) in labelRewrites { rewrite(token, to: label) }
                break
            }
            return .visitChildren
        }
    }
}
