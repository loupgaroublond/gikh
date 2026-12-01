// Internal: B→C's use of dictionary 5, macros and selectors (docs/bibliotek-generator.md §12.3),
// with one `fallback` source-map entry per rewritten word token (§12.4). swift-syntax types never
// appear in the public API.

import SwiftSyntax

enum Dictionary5Rules {

    /// The rewrites of dictionary 5 in one file: word token index → English text.
    static func rewrites(
        tree: SourceFileSyntax, tokens: [ModeBToken], names: [NameUse], dictionaries: ModeCDictionaries
    ) -> [Int: TreeRules.Rewrite] {
        guard !dictionaries.macros.isEmpty else { return [:] }
        var wordAtOutputStart: [Int: Int] = [:]
        for (index, token) in tokens.enumerated() where token.kind == .word {
            wordAtOutputStart[token.outputUTF8Range.lowerBound] = index
        }
        let declared = Set(names.filter { $0.occurrence == .declaration }.map { Array($0.text.unicodeScalars) })
        let visitor = Visitor(
            tokens: tokens, wordAtOutputStart: wordAtOutputStart, declared: declared, dictionaries: dictionaries)
        visitor.walk(tree)
        return visitor.rewrites
    }

    private final class Visitor: SyntaxVisitor {
        let tokens: [ModeBToken]
        let wordAtOutputStart: [Int: Int]
        let declared: Set<[Unicode.Scalar]>
        /// `#macro` entries by Yiddish signature text (exact scalars).
        var macros: [[Unicode.Scalar]: MacroSelectorDictionary.Entry] = [:]
        /// Selector entries: `#selector.<N>` namespace path → Yiddish signature → English.
        var selectors: [String: [[Unicode.Scalar]: MacroSelectorDictionary.Entry]] = [:]
        /// Dictionary-2 types: Yiddish plain name → the type's namespace (`Kit.Store`).
        var typeNamespaces: [[Unicode.Scalar]: [String]] = [:]
        /// Dictionary-2 members: Yiddish base name → the English base names it has.
        var englishBases: [[Unicode.Scalar]: Set<String>] = [:]
        var rewrites: [Int: TreeRules.Rewrite] = [:]

        init(
            tokens: [ModeBToken], wordAtOutputStart: [Int: Int], declared: Set<[Unicode.Scalar]>,
            dictionaries: ModeCDictionaries
        ) {
            self.tokens = tokens
            self.wordAtOutputStart = wordAtOutputStart
            self.declared = declared
            for entry in dictionaries.macros {
                let e = entry.entry
                if e.namespace == MacroSelectorDictionary.macroNamespace {
                    macros[Array(e.yiddish.text.unicodeScalars)] = entry
                } else if e.namespace.path.hasPrefix("#selector.") {
                    let type = String(e.namespace.path.dropFirst("#selector.".count))
                    selectors[type, default: [:]][Array(e.yiddish.text.unicodeScalars)] = entry
                }
            }
            for entry in dictionaries.bibliotek?.entries ?? [] {
                if entry.kind == .type, entry.yiddish.argumentLabels == nil {
                    typeNamespaces[Array(entry.yiddish.baseName.unicodeScalars), default: []]
                        .append(entry.namespace.path + "." + entry.english.baseName)
                }
                if !entry.yiddish.baseName.isEmpty {
                    englishBases[Array(entry.yiddish.baseName.unicodeScalars), default: []].insert(entry.english.baseName)
                }
            }
            super.init(viewMode: .sourceAccurate)
        }

        func index(of token: TokenSyntax) -> Int? {
            wordAtOutputStart[token.positionAfterSkippingLeadingTrivia.utf8Offset]
        }

        func modeB(_ token: TokenSyntax) -> String? { index(of: token).map { tokens[$0].text } }

        /// Writes `english` for the word token, unless it already reads so.
        func rewrite(_ token: TokenSyntax, to english: String, class fallbackClass: String, task: String) {
            guard let i = index(of: token), !HebrewText.sameScalars(tokens[i].text, english) else { return }
            rewrites[i] = TreeRules.Rewrite(text: english, kind: .fallback, fallbackClass: fallbackClass, task: task)
        }

        /// The macro entry for a use with this name token and (optional) argument labels.
        func entry(name: TokenSyntax, labels: [TokenSyntax?]?) -> MacroSelectorDictionary.Entry? {
            guard let base = modeB(name) else { return nil }
            var text = base
            if let labels {
                text += "(" + labels.map { ($0.flatMap(modeB) ?? "_") + ":" }.joined() + ")"
            }
            return macros[Array(text.unicodeScalars)]
        }

        func apply(_ entry: MacroSelectorDictionary.Entry, name: TokenSyntax, labels: [TokenSyntax?]?) {
            rewrite(name, to: entry.entry.english.baseName, class: "macro", task: entry.task)
            if let labels, let english = entry.entry.english.argumentLabels {
                for (token, label) in zip(labels, english) {
                    if let token { rewrite(token, to: label, class: "macro", task: entry.task) }
                }
            }
        }

        // Attribute macros (`@״מאָדעל`, `@״פֿראַגע(סאָרטיר: …)`).
        override func visit(_ node: AttributeSyntax) -> SyntaxVisitorContinueKind {
            guard let name = node.attributeName.as(IdentifierTypeSyntax.self)?.name else { return .visitChildren }
            var labels: [TokenSyntax?]?
            var list: LabeledExprListSyntax?
            if case .argumentList(let arguments)? = node.arguments {
                labels = arguments.map { $0.label }
                list = arguments
            } else if node.leftParen != nil {
                labels = []
            }
            guard let entry = entry(name: name, labels: labels) else { return .visitChildren }
            apply(entry, name: name, labels: labels)
            if entry.argumentsInEnglish, let list { englishMembers(in: Syntax(list), task: entry.task) }
            return .visitChildren
        }

        // Freestanding macros (`#״פּרעדיקאַט<…> { … }`) and `#selector`.
        override func visit(_ node: MacroExpansionExprSyntax) -> SyntaxVisitorContinueKind {
            if node.macroName.text == "selector" {
                selector(node.arguments)
                return .visitChildren
            }
            let labels: [TokenSyntax?]? = node.leftParen == nil ? nil : node.arguments.map { $0.label }
            if let entry = entry(name: node.macroName, labels: labels) {
                apply(entry, name: node.macroName, labels: labels)
                if entry.argumentsInEnglish {
                    englishMembers(in: Syntax(node.arguments), task: entry.task)
                    if let closure = node.trailingClosure { englishMembers(in: Syntax(closure), task: entry.task) }
                    for closure in node.additionalTrailingClosures { englishMembers(in: Syntax(closure), task: entry.task) }
                }
            }
            return .visitChildren
        }

        override func visit(_ node: MacroExpansionDeclSyntax) -> SyntaxVisitorContinueKind {
            let labels: [TokenSyntax?]? = node.leftParen == nil ? nil : node.arguments.map { $0.label }
            if let entry = entry(name: node.macroName, labels: labels) {
                apply(entry, name: node.macroName, labels: labels)
                if entry.argumentsInEnglish {
                    englishMembers(in: Syntax(node.arguments), task: entry.task)
                    if let closure = node.trailingClosure { englishMembers(in: Syntax(closure), task: entry.task) }
                }
            }
            return .visitChildren
        }

        /// `arguments: english`: member names not declared in this file whose Yiddish base has
        /// exactly one English base among the dictionary-2 entries.
        func englishMembers(in node: Syntax, task: String) {
            for token in node.tokens(viewMode: .sourceAccurate) {
                guard let parent = token.parent?.as(DeclReferenceExprSyntax.self), token.keyPathInParent == \DeclReferenceExprSyntax.baseName,
                    parent.keyPathInParent == \MemberAccessExprSyntax.declName
                        || parent.keyPathInParent == \KeyPathPropertyComponentSyntax.declName,
                    let text = modeB(token)
                else { continue }
                let scalars = Array(text.unicodeScalars)
                guard !declared.contains(scalars), let english = englishBases[scalars], english.count == 1 else { continue }
                rewrite(token, to: english.first!, class: "macro-argument", task: task)
            }
        }

        /// `#selector(<type>.<member>)`: the type stays, the member is written in English.
        func selector(_ arguments: LabeledExprListSyntax) {
            guard arguments.count == 1, let first = arguments.first,
                let access = first.expression.as(MemberAccessExprSyntax.self),
                let base = access.base?.as(DeclReferenceExprSyntax.self), let typeText = modeB(base.baseName),
                let namespaces = typeNamespaces[Array(typeText.unicodeScalars)], namespaces.count == 1,
                let table = selectors[namespaces[0]], let member = modeB(access.declName.baseName)
            else { return }
            var labelTokens: [TokenSyntax] = []
            var text = member
            if let names = access.declName.argumentNames {
                labelTokens = names.arguments.map(\.name)
                text += "(" + labelTokens.map { (modeB($0) ?? $0.text) + ":" }.joined() + ")"
            }
            guard let entry = table[Array(text.unicodeScalars)] else { return }
            let english = entry.entry.english
            rewrite(access.declName.baseName, to: english.baseName, class: "selector", task: entry.task)
            for (token, label) in zip(labelTokens, english.argumentLabels ?? []) where label != "_" {
                rewrite(token, to: label, class: "selector", task: entry.task)
            }
        }
    }
}
