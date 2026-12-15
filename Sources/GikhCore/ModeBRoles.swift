// Internal: parsing the parse text with swift-syntax and the role rules of
// docs/mode-b-lexer.md §8. swift-syntax types never appear in the public API.

import SwiftParser
import SwiftParserDiagnostics
import SwiftSyntax

enum ModeBRoles {

    static func parse(_ lexed: LexedModeB) -> ParsedModeB {
        parse(lexed, tree: Parser.parse(source: lexed.output))
    }

    /// The same, for a tree already parsed from `lexed.output` (B→C reads the tree again for its
    /// own rules and parses only once).
    static func parse(_ lexed: LexedModeB, tree: SourceFileSyntax) -> ParsedModeB {
        let tokens = lexed.tokens
        let outputLength = lexed.output.utf8.count
        let sourceEnd = tokens.last?.range.end ?? TextPosition(offset: 0, utf8Offset: 0, line: 1, column: 1)

        // Diagnostics, placed at the start of the Mode B token whose output contains them.
        let contentful = tokens.filter { !$0.outputUTF8Range.isEmpty }
        func position(ofOutputOffset offset: Int) -> TextPosition {
            if offset >= outputLength { return sourceEnd }
            var low = 0
            var high = contentful.count
            while low < high {
                let mid = (low + high) / 2
                if contentful[mid].outputUTF8Range.upperBound <= offset { low = mid + 1 } else { high = mid }
            }
            return low < contentful.count ? contentful[low].range.start : sourceEnd
        }
        let diagnostics = ParseDiagnosticsGenerator.diagnostics(for: tree)
            .map { ParseDiagnostic(message: $0.message, position: position(ofOutputOffset: $0.position.utf8Offset)) }
            .enumerated()
            .sorted { ($0.element.position.offset, $0.offset) < ($1.element.position.offset, $1.offset) }
            .map(\.element)

        // Names: identifier tokens that start where a word token's output starts.
        var wordAtOutputStart: [Int: Int] = [:]
        for (index, token) in tokens.enumerated() where token.kind == .word {
            wordAtOutputStart[token.outputUTF8Range.lowerBound] = index
        }
        var names: [(index: Int, use: NameUse)] = []
        var nameTokenIndices: Set<Int> = []
        for treeToken in tree.tokens(viewMode: .sourceAccurate) {
            switch treeToken.tokenKind {
            case .identifier, .dollarIdentifier: break
            // A label inside a compound name (`ב(אין:פֿאַר:)`) is a name whatever the word is:
            // swift-syntax keeps a reserved word there as a keyword token, where the same label
            // of a declaration or of a call is an identifier (docs/mode-b-lexer.md §8.3; task 0197).
            case .keyword where treeToken.keyPathInParent == \DeclNameArgumentSyntax.name: break
            default: continue
            }
            guard let index = wordAtOutputStart[treeToken.positionAfterSkippingLeadingTrivia.utf8Offset] else {
                continue
            }
            let word = tokens[index]
            // The detail of a declaration modifier (`private(set)`, `unowned(unsafe)`,
            // `nonisolated(unsafe)`) is an identifier to swift-syntax; when it is a keyword row's
            // word it is a keyword use, not a name (docs/b-to-c.md §3.4a, D-0041).
            if word.keywordSpelling != nil, treeToken.keyPathInParent == \DeclModifierDetailSyntax.detail { continue }
            let (role, occurrence) = role(of: treeToken)
            names.append(
                (
                    index,
                    NameUse(
                        text: word.text, range: word.range, role: role, occurrence: occurrence,
                        keywordSpelling: word.keywordSpelling)
                ))
            nameTokenIndices.insert(index)
        }
        names.sort { $0.index < $1.index }

        // Keyword uses: every converted token that is not a name.
        var keywords: [KeywordUse] = []
        for (index, token) in tokens.enumerated() {
            guard let english = token.keywordSpelling, !nameTokenIndices.contains(index) else { continue }
            keywords.append(KeywordUse(text: token.text, range: token.range, english: english))
        }

        return ParsedModeB(lexed: lexed, diagnostics: diagnostics, names: names.map(\.use), keywords: keywords)
    }

    // MARK: Roles (§8.5)

    static func role(of token: TokenSyntax) -> (NameRole, NameOccurrence) {
        // 1. Inside an `#if` / `#elseif` condition.
        var child = Syntax(token)
        while let parent = child.parent {
            if parent.is(IfConfigClauseSyntax.self), child.keyPathInParent == \IfConfigClauseSyntax.condition {
                return (.compilationCondition, .reference)
            }
            child = parent
        }

        guard let keyPath = token.keyPathInParent, let parent = token.parent else { return (.other, .reference) }

        // 2. Attribute names.
        if keyPath == \IdentifierTypeSyntax.name, parent.keyPathInParent == \AttributeSyntax.attributeName {
            return (.attribute, .reference)
        }
        if keyPath == \MemberTypeSyntax.name, parent.keyPathInParent == \AttributeSyntax.attributeName {
            return (.attribute, .reference)
        }

        switch keyPath {
        // 3.
        case \ImportPathComponentSyntax.name:
            return (.module, .reference)
        // 4, 5.
        case \MacroExpansionExprSyntax.macroName, \MacroExpansionDeclSyntax.macroName:
            return (.macro, .reference)
        case \MacroDeclSyntax.name:
            return (.macro, .declaration)
        // 6.
        case \StructDeclSyntax.name, \ClassDeclSyntax.name, \EnumDeclSyntax.name, \ProtocolDeclSyntax.name,
            \ActorDeclSyntax.name, \TypeAliasDeclSyntax.name, \AssociatedTypeDeclSyntax.name,
            \GenericParameterSyntax.name, \PrimaryAssociatedTypeSyntax.name:
            return (.type, .declaration)
        // 7.
        case \IdentifierTypeSyntax.name, \MemberTypeSyntax.name:
            return (.type, .reference)
        // 8.
        case \FunctionDeclSyntax.name, \IdentifierPatternSyntax.identifier, \EnumCaseElementSyntax.name,
            \AccessorParametersSyntax.name, \ClosureParameterSyntax.firstName, \ClosureParameterSyntax.secondName,
            \ClosureShorthandParameterSyntax.name, \ClosureCaptureSyntax.name, \FunctionParameterSyntax.secondName,
            \EnumCaseParameterSyntax.secondName:
            return (.value, .declaration)
        // 9.
        case \FunctionParameterSyntax.firstName, \EnumCaseParameterSyntax.firstName:
            return (.argumentLabel, .declaration)
        // 10.
        case \TupleTypeElementSyntax.firstName, \TupleTypeElementSyntax.secondName, \TuplePatternElementSyntax.label:
            return (.tupleLabel, .declaration)
        // 11.
        case \DeclNameArgumentSyntax.name, \MultipleTrailingClosureElementSyntax.label:
            return (.argumentLabel, .reference)
        // 12, 13.
        case \LabeledExprSyntax.label:
            let inTuple = parent.parent?.keyPathInParent == \TupleExprSyntax.elements
            return (inTuple ? .tupleLabel : .argumentLabel, .reference)
        // 14, 15.
        case \DeclReferenceExprSyntax.baseName:
            switch parent.keyPathInParent {
            case \MemberAccessExprSyntax.declName, \KeyPathPropertyComponentSyntax.declName:
                return (.member, .reference)
            default:
                return (.value, .reference)
            }
        // 16.
        default:
            return (.other, .reference)
        }
    }
}
