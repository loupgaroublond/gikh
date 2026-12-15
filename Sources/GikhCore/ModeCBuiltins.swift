// Internal: B→C's rules for the names the compiler itself fixes (docs/b-to-c.md §4.13 to §4.16; W09
// P8 to P11; D-0073 Q5 to Q8; D-0082 item 6), driven by the four sections W09 added to dictionary
// 5: implicit names (spelled out in Yiddish, no fallback), built-in attributes, the label of the
// compiler's `subscript(keyPath:)`, and tuple labels declared by frameworks. swift-syntax types
// never appear in the public API.

import SwiftSyntax

enum BuiltinRules {
    typealias Scalars = [Unicode.Scalar]

    static func plan(file: ModeCRuleFile, dictionaries: ModeCDictionaries, implicit: ImplicitNames) -> ModeCPlan {
        var attributes: [Scalars: MacroSelectorDictionary.Entry] = [:]
        var labels: [Scalars: MacroSelectorDictionary.Entry] = [:]
        var tupleLabels: [Scalars: MacroSelectorDictionary.Entry] = [:]
        for entry in dictionaries.macros {
            let key = Array(entry.entry.yiddish.baseName.unicodeScalars)
            switch entry.entry.namespace {
            case MacroSelectorDictionary.attributeNamespace: attributes[key] = entry
            case MacroSelectorDictionary.builtinLabelNamespace: labels[key] = entry
            case MacroSelectorDictionary.tupleLabelNamespace: tupleLabels[key] = entry
            default: break
            }
        }
        let hasImplicit = implicit.error != nil || implicit.newValue != nil || implicit.oldValue != nil
        guard hasImplicit || !attributes.isEmpty || !labels.isEmpty || !tupleLabels.isEmpty else { return ModeCPlan() }

        // §4.16: a tuple label is left alone when dictionary 2 has a member that is not called (a
        // `var`, a `case` or a type) with the same Yiddish name: the access could be that member.
        for entry in dictionaries.bibliotek?.entries ?? []
        where entry.kind == .variable || entry.kind == .enumCase || entry.kind == .type {
            tupleLabels[Array(entry.yiddish.baseName.unicodeScalars)] = nil
        }

        // The program's own declarations: the file's, and those of the other files of the target
        // through the facts (task 0134).
        let facts = dictionaries.targetFacts
        let own = OwnDeclarations(file: file)
        own.walk(file.tree)
        own.subscriptLabels.formUnion(facts.ownSubscriptLabels.map { Array($0.unicodeScalars) })
        own.tupleLabels.formUnion(facts.tupleLabelSet)
        own.names = file.declared.union(facts.declaredNameSet)
        own.attributeNames = file.declaredTypes.union(facts.declaredNameSet)
        let visitor = Visitor(
            file: file, implicit: implicit, attributes: attributes, labels: labels, tupleLabels: tupleLabels, own: own)
        visitor.walk(file.tree)
        return visitor.plan
    }

    /// What the file declares that makes a rule stand back: subscripts by the label of their first
    /// parameter, and the labels of tuple types and tuple literals.
    private final class OwnDeclarations: SyntaxVisitor {
        let file: ModeCRuleFile
        var subscriptLabels: Set<Scalars> = []
        /// The labels of the tuple types and tuple literals of the file and, through the facts,
        /// of the other files of the target.
        var tupleLabels: Set<Scalars> = []
        /// Every name the file or the target declares (a tuple label stands back for it).
        var names: Set<Scalars> = []
        /// The file's types and every name the target declares (an attribute stands back for it).
        var attributeNames: Set<Scalars> = []

        init(file: ModeCRuleFile) {
            self.file = file
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: SubscriptDeclSyntax) -> SyntaxVisitorContinueKind {
            if let first = node.parameterClause.parameters.first { subscriptLabels.insert(file.name(first.firstName)) }
            return .visitChildren
        }

        override func visit(_ node: TupleTypeElementSyntax) -> SyntaxVisitorContinueKind {
            if let label = OwnNames.label(of: node, in: file) { tupleLabels.insert(label) }
            return .visitChildren
        }

        override func visit(_ node: TupleExprSyntax) -> SyntaxVisitorContinueKind {
            tupleLabels.formUnion(OwnNames.labels(of: node, in: file))
            return .visitChildren
        }
    }

    private final class Visitor: SyntaxVisitor {
        let file: ModeCRuleFile
        let implicit: ImplicitNames
        let attributes: [Scalars: MacroSelectorDictionary.Entry]
        let labels: [Scalars: MacroSelectorDictionary.Entry]
        let tupleLabels: [Scalars: MacroSelectorDictionary.Entry]
        let own: OwnDeclarations
        var plan = ModeCPlan()

        init(
            file: ModeCRuleFile, implicit: ImplicitNames, attributes: [Scalars: MacroSelectorDictionary.Entry],
            labels: [Scalars: MacroSelectorDictionary.Entry], tupleLabels: [Scalars: MacroSelectorDictionary.Entry],
            own: OwnDeclarations
        ) {
            self.file = file
            self.implicit = implicit
            self.attributes = attributes
            self.labels = labels
            self.tupleLabels = tupleLabels
            self.own = own
            super.init(viewMode: .sourceAccurate)
        }

        private func rewrite(
            _ token: TokenSyntax, in table: [Scalars: MacroSelectorDictionary.Entry], class fallbackClass: String
        ) {
            guard let i = file.index(of: token), let entry = table[Array(file.tokens[i].text.unicodeScalars)] else { return }
            plan.rewrite(i, to: entry.entry.english.baseName, in: file, fallbackClass: fallbackClass, task: entry.task)
        }

        // MARK: P8, implicit names (§4.13)

        /// Whether `body` refers to the implicit `name`: a bare reference that nothing between it
        /// and the body declares (a nested clause that binds the same implicit name included).
        private func refers(_ body: CodeBlockSyntax, to name: Scalars) -> Bool {
            let boundary = Syntax(body)
            return body.tokens(viewMode: .sourceAccurate).contains { token in
                guard let reference = ModeCScope.isBareReference(token), file.name(token) == name else { return false }
                return !ModeCScope.isShadowed(reference, name: name, in: file, implicit: implicit, boundary: boundary)
            }
        }

        private func nameText(_ name: Scalars) -> String { String(String.UnicodeScalarView(name)) }

        override func visit(_ node: CatchClauseSyntax) -> SyntaxVisitorContinueKind {
            if node.catchItems.isEmpty, let name = implicit.error, let keyword = file.index(of: node.catchKeyword),
                refers(node.body, to: name)
            {
                plan.after[keyword] = [
                    ModeCPlan.Insertion(leading: " ", text: "let", kind: .keyword),
                    ModeCPlan.Insertion(leading: " ", text: nameText(name), kind: .name),
                ]
            }
            return .visitChildren
        }

        override func visit(_ node: AccessorDeclSyntax) -> SyntaxVisitorContinueKind {
            if let name = implicit.name(ofAccessor: node), let body = node.body,
                let keyword = file.index(of: node.accessorSpecifier), refers(body, to: name)
            {
                plan.after[keyword] = [
                    ModeCPlan.Insertion(text: "(", kind: .text), ModeCPlan.Insertion(text: nameText(name), kind: .name),
                    ModeCPlan.Insertion(text: ")", kind: .text),
                ]
            }
            return .visitChildren
        }

        // MARK: P10, built-in attributes (§4.14)

        override func visit(_ node: AttributeSyntax) -> SyntaxVisitorContinueKind {
            if let type = node.attributeName.as(IdentifierTypeSyntax.self), type.genericArgumentClause == nil,
                let name = file.scalars(type.name), !own.attributeNames.contains(name)
            {
                rewrite(type.name, in: attributes, class: "attribute")
            }
            return .visitChildren
        }

        // MARK: P9, the compiler's `subscript(keyPath:)` (§4.15)

        override func visit(_ node: SubscriptCallExprSyntax) -> SyntaxVisitorContinueKind {
            if node.arguments.count == 1, node.trailingClosure == nil, let label = node.arguments.first?.label,
                let name = file.scalars(label), !own.subscriptLabels.contains(name)
            {
                rewrite(label, in: labels, class: "builtin-label")
            }
            return .visitChildren
        }

        // MARK: P11, tuple labels declared by frameworks (§4.16)

        private func tupleLabel(_ token: TokenSyntax) {
            guard let name = file.scalars(token), !own.names.contains(name), !own.tupleLabels.contains(name) else {
                return
            }
            rewrite(token, in: tupleLabels, class: "tuple-label")
        }

        override func visit(_ node: KeyPathPropertyComponentSyntax) -> SyntaxVisitorContinueKind {
            if node.declName.argumentNames == nil { tupleLabel(node.declName.baseName) }
            return .visitChildren
        }

        override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
            guard node.base != nil, node.declName.argumentNames == nil else { return .visitChildren }
            if let call = node.parent?.as(FunctionCallExprSyntax.self), call.calledExpression.id == node.id {
                return .visitChildren
            }
            tupleLabel(node.declName.baseName)
            return .visitChildren
        }
    }
}
