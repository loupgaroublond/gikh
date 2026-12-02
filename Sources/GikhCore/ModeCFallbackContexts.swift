// Internal: B→C's three fallback contexts of dictionary 2 (docs/bibliotek-generator.md §10, §16.1
// item 4; D-0071 item 6; tasks 0093, 0094, 0095): `override`, `enum-case-pattern` and `variadic`.
// Each rewritten word token becomes one `fallback` source-map entry, so C→B restores it. The rules
// are stated in docs/b-to-c.md §4.7. swift-syntax types never appear in the public API.

import SwiftSyntax

enum FallbackContextRules {

    /// What the three contexts decide in one file: word tokens written in English, and the
    /// English labels inserted before a parameter name (D-0082 item 1, D-0085).
    static func plan(
        tree: SourceFileSyntax, tokens: [ModeBToken], names: [NameUse], dictionaries: ModeCDictionaries
    ) -> ModeCPlan {
        guard dictionaries.bibliotek != nil || !dictionaries.variadics.isEmpty else { return ModeCPlan() }
        var wordAtOutputStart: [Int: Int] = [:]
        for (index, token) in tokens.enumerated() where token.kind == .word {
            wordAtOutputStart[token.outputUTF8Range.lowerBound] = index
        }
        // What the file declares, and what the other files of the target declare (the prepass,
        // docs/b-to-c.md §4.9a; D-0080 item 1).
        let facts = dictionaries.targetFacts
        var declared = Set(names.filter { $0.occurrence == .declaration }.map { Array($0.text.unicodeScalars) })
        declared.formUnion(facts.declaredNames.map { Array($0.unicodeScalars) })
        let tables = Tables(dictionaries: dictionaries)

        let own = OwnDeclarations(tokens: tokens, wordAtOutputStart: wordAtOutputStart, tables: tables)
        own.walk(tree)
        for member in facts.ownMembers {
            guard let kind = DeclarationKind(rawValue: member.kind) else { continue }
            own.memberSignatures.insert(Tables.OverrideKey(kind: kind, signature: Array(member.signature.unicodeScalars)))
        }
        own.caseNames.formUnion(facts.ownCases.map { Array($0.unicodeScalars) })
        let visitor = Visitor(
            tokens: tokens, wordAtOutputStart: wordAtOutputStart, tables: tables, own: own, declared: declared)
        visitor.walk(tree)
        var plan = ModeCPlan()
        plan.rewrites = visitor.rewrites
        plan.before = visitor.insertions
        return plan
    }

    typealias Scalars = [Unicode.Scalar]

    /// The label B→C writes for the first label of an implicit `.init(…)` it refuses (task 0163):
    /// no initializer has it, so the compiler rejects the call, and its text says what to do.
    static let refusedImplicitInitializer = "gikh_writeTheTypeNameBeforeInit_task0163"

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
        /// The manifest's task per fallback class (for the fallback report, docs/b-to-c.md §4.11).
        var tasks: [FallbackClass: String] = [:]

        struct OverrideKey: Hashable {
            var kind: DeclarationKind
            var signature: Scalars
        }

        init(dictionaries: ModeCDictionaries) {
            variadics = dictionaries.variadics
            guard let manifest = dictionaries.bibliotek else { return }
            umbrella = Array(manifest.umbrella.unicodeScalars)
            tasks = manifest.fallbackTasks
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
        /// A `func` or `var` carrying `static` or `class`.
        var isStatic = false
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
                    overrides: hasModifier(function.modifiers, [.override]),
                    isStatic: hasModifier(function.modifiers, [.static, .class]))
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
            let isStatic = hasModifier(variable.modifiers, [.static, .class])
            return variable.bindings.compactMap { binding in
                guard let pattern = binding.pattern.as(IdentifierPatternSyntax.self),
                    let text = modeB(pattern.identifier)
                else { return nil }
                return MemberDeclaration(
                    kind: .variable, signature: Array(text.unicodeScalars), name: pattern.identifier, parameters: [],
                    overrides: overrides, isStatic: isStatic)
            }
        }
        return []
    }

    /// What the file declares itself: member signatures without `override`/`required` (the
    /// `override` rule skips those) and the names of enum cases and of `static`/`class` members (the
    /// `enum-case-pattern` rule skips those; D-0080, task 0120 F3);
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
            for member in FallbackContextRules.members(of: node, modeB: modeB) {
                if !member.overrides {
                    memberSignatures.insert(Tables.OverrideKey(kind: member.kind, signature: member.signature))
                }
                if member.isStatic, let name = member.name, let text = modeB(name) {
                    caseNames.insert(Array(text.unicodeScalars))
                }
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
        /// Word token index → the English label inserted before it.
        var insertions: [Int: [ModeCPlan.Insertion]] = [:]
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
        func rewrite(_ token: TokenSyntax, to english: String, class fallbackClass: FallbackClass) {
            guard let i = wordAtOutputStart[token.positionAfterSkippingLeadingTrivia.utf8Offset],
                !HebrewText.sameScalars(tokens[i].text, english)
            else { return }
            rewrites[i] = TreeRules.Rewrite(
                text: english, kind: .fallback, fallbackClass: fallbackClass.rawValue, task: tables.tasks[fallbackClass] ?? "")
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
            ownVariadicInitializers(node)
            return .visitChildren
        }

        /// `extension ״ט { init(l1 …) }` (task 0163, D-0126): an initializer the program declares in
        /// an extension of the one library type of that name, that writes at least one label and
        /// all of whose labels are those of a variadic entry of that type's initializer (the
        /// condition `variadicInitializer` puts on a call), gets the English labels that rule
        /// writes at its calls. So a call chooses between it and the type's originals as its
        /// English twin does. The first entry in order wins, as at the call. With a separate
        /// internal name the label is replaced; without one the English label is inserted and the
        /// Yiddish word stays as the internal name (as the `override` rule does, D-0085).
        private func ownVariadicInitializers(_ node: ExtensionDeclSyntax) {
            guard !tables.variadics.isEmpty, let namespace = extendedLibraryType(node) else { return }
            for member in FallbackContextRules.members(of: node.memberBlock, modeB: modeB)
            where member.kind == .initializer && !member.overrides {
                let labelled = member.parameters.filter { $0.first != nil }
                guard let english = variadicInitializerLabels(namespace, labelled.compactMap(\.first)) else { continue }
                for (parameter, (token, label)) in zip(labelled, english) {
                    guard let index = wordAtOutputStart[token.positionAfterSkippingLeadingTrivia.utf8Offset],
                        !HebrewText.sameScalars(tokens[index].text, label)
                    else { continue }
                    if parameter.hasSecondName {
                        rewrite(token, to: label, class: .variadic)
                    } else {
                        insertions[index] = [
                            ModeCPlan.Insertion(
                                text: label, kind: .fallback, trailing: " ",
                                fallbackClass: FallbackClass.variadic.rawValue, task: tables.tasks[.variadic] ?? "")
                        ]
                    }
                }
            }
        }

        /// The namespace of the library type an extension extends: `extension ״ט` (a name the
        /// program does not declare) or `extension ״מ.״ט` (`״מ` a library module), when exactly
        /// one library type has that name.
        private func extendedLibraryType(_ node: ExtensionDeclSyntax) -> String? {
            if let type = node.extendedType.as(IdentifierTypeSyntax.self), type.genericArgumentClause == nil {
                return libraryType(type.name)
            }
            if let type = node.extendedType.as(MemberTypeSyntax.self), type.genericArgumentClause == nil,
                let module = type.baseType.as(IdentifierTypeSyntax.self), module.genericArgumentClause == nil
            {
                return libraryType(type.name, in: module.name)
            }
            return nil
        }

        private func libraryType(_ name: TokenSyntax) -> String? {
            guard let text = scalars(name), !declared.contains(text) else { return nil }
            return tables.uniqueTypeNamespace(text)
        }

        private func libraryType(_ name: TokenSyntax, in module: TokenSyntax) -> String? {
            guard let qualifier = scalars(module), let text = scalars(name),
                let namespace = tables.uniqueTypeNamespace(text)
            else { return nil }
            if qualifier == tables.umbrella { return namespace }
            guard let english = tables.modules[qualifier], namespace.hasPrefix(english + ".") else { return nil }
            return namespace
        }

        /// The library type whose extension the node stands in directly (not in a type nested in
        /// it): what `Self` and `self.init` mean there.
        private func enclosingLibraryType(_ node: some SyntaxProtocol) -> String? {
            var parent = node.parent
            while let current = parent {
                if let owner = current.as(ExtensionDeclSyntax.self) { return extendedLibraryType(owner) }
                if current.is(StructDeclSyntax.self) || current.is(ClassDeclSyntax.self) || current.is(EnumDeclSyntax.self)
                    || current.is(ActorDeclSyntax.self) || current.is(ProtocolDeclSyntax.self)
                {
                    return nil
                }
                parent = current.parent
            }
            return nil
        }

        /// The library type an expression names: `״ט`, `״מ.״ט`, or `Self` in an extension of one.
        private func libraryType(_ expression: ExprSyntax) -> String? {
            if let reference = expression.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil {
                if reference.baseName.tokenKind == .keyword(.Self) { return enclosingLibraryType(reference) }
                return libraryType(reference.baseName)
            }
            if let access = expression.as(MemberAccessExprSyntax.self), access.declName.argumentNames == nil,
                let module = access.base?.as(DeclReferenceExprSyntax.self), module.argumentNames == nil
            {
                return libraryType(access.declName.baseName, in: module.baseName)
            }
            return nil
        }

        /// What an expression that names an initializer names: the library type, and the argument
        /// names when it writes them (`״ט.init(l1:)`). The forms: `T`, `T.init` and `self.init`,
        /// `T` as in `libraryType`.
        private func initializerOfLibraryType(_ callee: ExprSyntax) -> (namespace: String, names: DeclNameArgumentsSyntax?)? {
            if let access = callee.as(MemberAccessExprSyntax.self), access.declName.baseName.tokenKind == .keyword(.`init`),
                let base = access.base
            {
                let namespace: String?
                if let reference = base.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil,
                    reference.baseName.tokenKind == .keyword(.`self`)
                {
                    namespace = enclosingLibraryType(reference)
                } else {
                    namespace = libraryType(base)
                }
                return namespace.map { ($0, access.declName.argumentNames) }
            }
            return libraryType(callee).map { ($0, nil) }
        }

        /// The English label per label token, when there is at least one and all of them are
        /// Yiddish labels of one variadic entry of the type's initializer. The first entry in
        /// order wins.
        private func variadicInitializerLabels(_ namespace: String, _ labels: [TokenSyntax]) -> [(TokenSyntax, String)]? {
            guard !labels.isEmpty else { return nil }
            for entry in tables.variadics
            where entry.english.baseName == "init" && HebrewText.sameScalars(entry.namespace.path, namespace) {
                if let english = englishLabels(of: entry, for: labels) { return english }
            }
            return nil
        }

        /// `״ט.init(l1:l2:)` (task 0163): a reference to an initializer by its labels
        /// gets the English labels on the condition of `variadicInitializer`.
        private func variadicInitializerReference(_ expression: ExprSyntax) {
            guard !tables.variadics.isEmpty, let target = initializerOfLibraryType(expression), let names = target.names
            else { return }
            let labels = names.arguments.map(\.name).filter { $0.tokenKind != .wildcard }
            for (token, label) in variadicInitializerLabels(target.namespace, labels) ?? [] {
                rewrite(token, to: label, class: .variadic)
            }
        }

        override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
            if let names = node.declName.argumentNames {
                variadicInitializerReference(ExprSyntax(node))
                implicitInitializer(node, labels: names.arguments.map(\.name).filter { $0.tokenKind != .wildcard })
            } else if let call = node.parent?.as(FunctionCallExprSyntax.self), call.calledExpression.id == node.id {
                implicitInitializer(node, labels: call.arguments.compactMap { $0.label })
            }
            return .visitChildren
        }

        /// Per variadic entry of an initializer: whether the program (this file, or the target by
        /// its facts) declares an initializer that writes a label and all of whose labels are the
        /// entry's. By labels, not by type: the facts do not say where an initializer stands.
        private lazy var entriesWithOwnInitializer: [Bool] = tables.variadics.map { entry in
            guard entry.english.baseName == "init" else { return false }
            let yiddish = entry.yiddish.argumentLabels ?? []
            return own.memberSignatures.contains { key in
                guard key.kind == .initializer else { return false }
                let labels = String(String.UnicodeScalarView(key.signature)).dropFirst().dropLast()
                    .split(separator: ":").filter { $0 != "_" }
                return !labels.isEmpty
                    && labels.allSatisfy { label in yiddish.contains { HebrewText.sameScalars($0, String(label)) } }
            }
        }

        /// `.init(l1: …)` and `.init(l1:)` with no type written (task 0163): when its labels are all
        /// those of a variadic entry whose labels an own initializer has too, the call may mean
        /// that initializer, which `ownVariadicInitializers` writes in English when it extends the
        /// library type, or another type's. Syntax cannot tell which, so the call is refused: its
        /// first label is written as `refusedImplicitInitializer`, a label no initializer has, and
        /// the compiler reports the call at its line. (An error of B→C's own would be a new
        /// `BToCError` case, which the locked `fp(_: BToCError)` of the tests does not allow.)
        private func implicitInitializer(_ node: MemberAccessExprSyntax, labels: [TokenSyntax]) {
            guard node.base == nil, node.declName.baseName.tokenKind == .keyword(.`init`), let first = labels.first
            else { return }
            for (entry, hasOwn) in zip(tables.variadics, entriesWithOwnInitializer)
            where hasOwn && englishLabels(of: entry, for: labels) != nil {
                rewrite(first, to: FallbackContextRules.refusedImplicitInitializer, class: .variadic)
                return
            }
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
            var labelInsertions: [(Int, String)] = []
            if member.kind != .variable {
                guard let labels = english.argumentLabels, labels.count == member.parameters.count else { return }
                for (parameter, label) in zip(member.parameters, labels) {
                    let yiddish = parameter.first.flatMap(modeB) ?? "_"
                    if HebrewText.sameScalars(yiddish, label) { continue }
                    // `_` cannot become a word, nor a word `_`: then the whole declaration stays
                    // Yiddish and the compiler reports it.
                    guard let token = parameter.first, label != "_",
                        let index = wordAtOutputStart[token.positionAfterSkippingLeadingTrivia.utf8Offset]
                    else { return }
                    // With a separate internal name the label is replaced; without one the English
                    // label is inserted and the Yiddish word stays as the internal name (D-0085).
                    if parameter.hasSecondName {
                        labelRewrites.append((token, label))
                    } else {
                        labelInsertions.append((index, label))
                    }
                }
            }
            if let name = member.name { rewrite(name, to: english.baseName, class: .override) }
            for (token, label) in labelRewrites { rewrite(token, to: label, class: .override) }
            for (index, label) in labelInsertions {
                insertions[index] = [
                    ModeCPlan.Insertion(
                        text: label, kind: .fallback, trailing: " ", fallbackClass: FallbackClass.override.rawValue,
                        task: tables.tasks[.override] ?? "")
                ]
            }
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
            rewrite(token, to: first.english.baseName, class: .enumCasePattern)
        }

        // MARK: variadic (task 0095)

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            guard !tables.variadics.isEmpty else { return .visitChildren }
            if variadicInitializer(node) { return .visitChildren }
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
            // A name the program declares (in this file or, with the prepass, anywhere in the
            // target) is the program's; a module-qualified call always means the library's (D-0080
            // items 1 and 3).
            guard let name = scalars(nameToken), module != nil || !declared.contains(name) else { return .visitChildren }
            let labels: [TokenSyntax] = node.arguments.compactMap { $0.label }
            for entry in tables.variadics {
                let isModule = !entry.namespace.path.contains(".")
                guard isModule == moduleLevel, module == nil || entry.namespace.path == module!,
                    entry.yiddish.baseName.unicodeScalars.elementsEqual(name)
                else { continue }
                guard let labelRewrites = englishLabels(of: entry, for: labels) else { continue }
                rewrite(nameToken, to: entry.english.baseName, class: .variadic)
                for (token, label) in labelRewrites { rewrite(token, to: label, class: .variadic) }
                break
            }
            return .visitChildren
        }

        /// The English label per label token of a call, when every one is a Yiddish label of `entry`.
        private func englishLabels(of entry: DictionaryEntry, for labels: [TokenSyntax]) -> [(TokenSyntax, String)]? {
            let yiddishLabels = entry.yiddish.argumentLabels ?? []
            let englishLabels = entry.english.argumentLabels ?? []
            var result: [(TokenSyntax, String)] = []
            for token in labels {
                guard let text = modeB(token),
                    let index = yiddishLabels.firstIndex(where: { HebrewText.sameScalars($0, text) }),
                    index < englishLabels.count
                else { return nil }
                result.append((token, englishLabels[index]))
            }
            return result
        }

        /// `״ט(l1: …)` (task 0140, D-0111 item 3): a call whose callee is the Yiddish name of exactly
        /// one library type, that writes at least one label, and all of whose labels are those of a
        /// variadic entry of that type's initializer. The labels are written in English and the type
        /// name stays, so the call reaches the type's original initializers, the variadic one
        /// included, as its English twin does. The first entry in order wins. True when applied.
        /// The callee may also be `״מ.״ט`, `״ט.init`, or `Self`, `Self.init` and `self.init` in an
        /// extension of the type (task 0163): an initializer the program declares there carries
        /// the English labels too (`ownVariadicInitializers`).
        private func variadicInitializer(_ node: FunctionCallExprSyntax) -> Bool {
            guard let target = initializerOfLibraryType(node.calledExpression), target.names == nil,
                let labelRewrites = variadicInitializerLabels(target.namespace, node.arguments.compactMap { $0.label })
            else { return false }
            for (token, label) in labelRewrites { rewrite(token, to: label, class: .variadic) }
            return true
        }
    }
}
