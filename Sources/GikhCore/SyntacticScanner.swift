// Internal: `gikh scan` without a build (docs/tooling.md §3.4): the names a Mode A source uses
// that it does not declare, from syntax only.

import SwiftParser
import SwiftSyntax

enum SyntacticScanner {
    static func resolve(_ sources: [SourceText]) -> [ResolvedSymbol] {
        let trees = sources.map { (source: $0, tree: Parser.parse(source: $0.text)) }
        let declarations = DeclaredNames(viewMode: .sourceAccurate)
        for item in trees { declarations.walk(item.tree) }
        var rows: [String: (namespace: String, signature: String, kind: ScanKind, uses: [SymbolUse])] = [:]
        var order: [String] = []
        for item in trees {
            let collector = NameUses(
                declared: declarations.names,
                converter: SourceLocationConverter(fileName: item.source.file, tree: item.tree))
            collector.walk(item.tree)
            for use in collector.uses {
                let key = use.namespace + "\u{0}" + use.signature + "\u{0}" + use.kind.rawValue
                if rows[key] == nil {
                    rows[key] = (use.namespace, use.signature, use.kind, [])
                    order.append(key)
                }
                rows[key]!.uses.append(SymbolUse(file: item.source.file, line: use.line))
            }
        }
        let symbols = order.compactMap { rows[$0] }.compactMap { row -> ResolvedSymbol? in
            guard let signature = try? Signature(parsing: row.signature) else { return nil }
            return ResolvedSymbol(
                group: nil, module: "?", namespace: Namespace(row.namespace), english: signature, kind: row.kind,
                contexts: [], uses: row.uses.sorted(), unresolved: false)
        }
        return ResolvedOrder.sorted(symbols)
    }

    static func name(_ token: TokenSyntax) -> String {
        var text = token.text
        if text.hasPrefix("`"), text.hasSuffix("`"), text.count >= 2 { text = String(text.dropFirst().dropLast()) }
        return text
    }

    static func isCapitalized(_ text: String) -> Bool {
        text.unicodeScalars.first.map(HebrewText.isASCIIUpper) ?? false
    }
}

/// Every name the project declares: types, functions, properties, cases, parameters, locals.
private final class DeclaredNames: SyntaxVisitor {
    var names: Set<String> = []

    private func add(_ token: TokenSyntax?) {
        guard let token else { return }
        let text = SyntacticScanner.name(token)
        if text != "_" { names.insert(text) }
    }

    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind { add(node.name); return .visitChildren }
    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind { add(node.name); return .visitChildren }
    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind { add(node.name); return .visitChildren }
    override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind { add(node.name); return .visitChildren }
    override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind { add(node.name); return .visitChildren }
    override func visit(_ node: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind { add(node.name); return .visitChildren }
    override func visit(_ node: AssociatedTypeDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name)
        return .visitChildren
    }
    override func visit(_ node: MacroDeclSyntax) -> SyntaxVisitorContinueKind { add(node.name); return .visitChildren }
    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind { add(node.name); return .visitChildren }
    override func visit(_ node: EnumCaseElementSyntax) -> SyntaxVisitorContinueKind {
        add(node.name)
        return .visitChildren
    }
    override func visit(_ node: IdentifierPatternSyntax) -> SyntaxVisitorContinueKind {
        add(node.identifier)
        return .visitChildren
    }
    override func visit(_ node: FunctionParameterSyntax) -> SyntaxVisitorContinueKind {
        add(node.secondName ?? node.firstName)
        return .visitChildren
    }
    override func visit(_ node: EnumCaseParameterSyntax) -> SyntaxVisitorContinueKind {
        add(node.secondName ?? node.firstName)
        return .visitChildren
    }
    override func visit(_ node: ClosureParameterSyntax) -> SyntaxVisitorContinueKind {
        add(node.secondName ?? node.firstName)
        return .visitChildren
    }
    override func visit(_ node: ClosureShorthandParameterSyntax) -> SyntaxVisitorContinueKind {
        add(node.name)
        return .visitChildren
    }
    override func visit(_ node: GenericParameterSyntax) -> SyntaxVisitorContinueKind {
        add(node.name)
        return .visitChildren
    }
}

/// The uses of TL §3.4's table, in source order.
private final class NameUses: SyntaxVisitor {
    struct Use {
        var namespace: String
        var signature: String
        var kind: ScanKind
        var line: Int
    }

    let declared: Set<String>
    let converter: SourceLocationConverter
    var uses: [Use] = []

    private static let excluded: Set<String> = ["self", "Self", "super", "init", "Type", "Protocol", "_"]

    init(declared: Set<String>, converter: SourceLocationConverter) {
        self.declared = declared
        self.converter = converter
        super.init(viewMode: .sourceAccurate)
    }

    private func line(_ token: TokenSyntax) -> Int {
        converter.location(for: token.positionAfterSkippingLeadingTrivia).line
    }

    private func isUsable(_ name: String) -> Bool {
        !name.isEmpty && !Self.excluded.contains(name) && !name.hasPrefix("$") && !declared.contains(name)
            && ToolingText.isIdentifier(name)
    }

    private func record(_ namespace: String, _ signature: String, _ kind: ScanKind, _ token: TokenSyntax) {
        uses.append(Use(namespace: namespace, signature: signature, kind: kind, line: line(token)))
    }

    /// A capitalized name the project does not declare.
    private func frameworkType(_ expression: ExprSyntax?) -> (name: String, token: TokenSyntax)? {
        guard let reference = expression?.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil else {
            return nil
        }
        let name = SyntacticScanner.name(reference.baseName)
        guard SyntacticScanner.isCapitalized(name), isUsable(name) else { return nil }
        return (name, reference.baseName)
    }

    /// The expression without a generic specialization (`Dictionary<String, Int>` →
    /// `Dictionary`, task 0116 F4); the generic arguments are walked, so they count as types.
    private func unspecialized(_ expression: ExprSyntax?) -> ExprSyntax? {
        guard let specialization = expression?.as(GenericSpecializationExprSyntax.self) else { return expression }
        walk(specialization.genericArgumentClause)
        return specialization.expression
    }

    private func signature(_ base: String, _ labels: [String]) -> String {
        base + "(" + labels.map { $0 + ":" }.joined() + ")"
    }

    private func labels(
        _ arguments: LabeledExprListSyntax, trailing: ClosureExprSyntax?,
        additional: MultipleTrailingClosureElementListSyntax
    ) -> [String] {
        var result = arguments.map { $0.label.map(SyntacticScanner.name) ?? "_" }
        if trailing != nil { result.append("_") }
        for closure in additional { result.append(SyntacticScanner.name(closure.label)) }
        return result
    }

    // MARK: Types

    override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
        let name = SyntacticScanner.name(node.name)
        if isUsable(name) { record("?", name, .type, node.name) }
        return .visitChildren
    }

    /// `A.B` (and `A.B.C`): the base as a type, and each member in the namespace of its base path.
    override func visit(_ node: MemberTypeSyntax) -> SyntaxVisitorContinueKind {
        var components: [String] = []
        var base: TypeSyntax? = node.baseType
        while let current = base {
            if let member = current.as(MemberTypeSyntax.self) {
                components.insert(SyntacticScanner.name(member.name), at: 0)
                base = member.baseType
            } else if let identifier = current.as(IdentifierTypeSyntax.self) {
                components.insert(SyntacticScanner.name(identifier.name), at: 0)
                base = nil
            } else {
                components = []
                base = nil
            }
        }
        let name = SyntacticScanner.name(node.name)
        if let first = components.first, isUsable(first), ToolingText.isIdentifier(name), name != "Type", name != "Protocol" {
            record("?." + components.joined(separator: "."), name, .type, node.name)
        }
        return .visitChildren
    }

    // MARK: Calls and member accesses

    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        let callLabels = labels(node.arguments, trailing: node.trailingClosure, additional: node.additionalTrailingClosures)
        let callee = unspecialized(node.calledExpression) ?? node.calledExpression
        if let reference = callee.as(DeclReferenceExprSyntax.self) {
            let name = SyntacticScanner.name(reference.baseName)
            if SyntacticScanner.isCapitalized(name) {
                if isUsable(name) {
                    record("?", name, .type, reference.baseName)
                    record("?." + name, signature("init", callLabels), .initializer, reference.baseName)
                }
            } else if isUsable(name) {
                record("?", signature(name, callLabels), .function, reference.baseName)
            }
        } else if let access = callee.as(MemberAccessExprSyntax.self) {
            let member = SyntacticScanner.name(access.declName.baseName)
            let accessBase = unspecialized(access.base)
            if let type = frameworkType(accessBase) {
                record("?", type.name, .type, type.token)
                if member == "init" {
                    record("?." + type.name, signature("init", callLabels), .initializer, access.declName.baseName)
                } else if ToolingText.isIdentifier(member), !member.hasPrefix("$") {
                    record("?." + type.name, signature(member, callLabels), .function, access.declName.baseName)
                }
            } else {
                if member != "init", isUsable(member) {
                    record("?", signature(member, callLabels), .function, access.declName.baseName)
                }
                if let base = accessBase { walk(base) }
            }
        } else {
            walk(callee)
        }
        walk(node.arguments)
        if let trailing = node.trailingClosure { walk(trailing) }
        walk(node.additionalTrailingClosures)
        return .skipChildren
    }

    override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
        let member = SyntacticScanner.name(node.declName.baseName)
        let base = unspecialized(node.base)
        if let type = frameworkType(base) {
            record("?", type.name, .type, type.token)
            if ToolingText.isIdentifier(member), !Self.excluded.contains(member) {
                record("?." + type.name, member, .variable, node.declName.baseName)
            }
            return .skipChildren
        }
        if isUsable(member) { record("?", member, .variable, node.declName.baseName) }
        if let base { walk(base) }
        return .skipChildren
    }

    // MARK: Attributes and macros

    override func visit(_ node: AttributeSyntax) -> SyntaxVisitorContinueKind {
        if let identifier = node.attributeName.as(IdentifierTypeSyntax.self) {
            let name = SyntacticScanner.name(identifier.name)
            if SyntacticScanner.isCapitalized(name), isUsable(name) { record("?", name, .type, identifier.name) }
            if let arguments = identifier.genericArgumentClause { walk(arguments) }
        } else {
            walk(node.attributeName)
        }
        if let arguments = node.arguments { walk(arguments) }
        return .skipChildren
    }

    override func visit(_ node: MacroExpansionExprSyntax) -> SyntaxVisitorContinueKind {
        let name = SyntacticScanner.name(node.macroName)
        if ToolingText.isIdentifier(name) {
            record(MacroSelectorDictionary.macroNamespace.path, name, .macro, node.macroName)
        }
        return .visitChildren
    }

    override func visit(_ node: MacroExpansionDeclSyntax) -> SyntaxVisitorContinueKind {
        let name = SyntacticScanner.name(node.macroName)
        if ToolingText.isIdentifier(name) {
            record(MacroSelectorDictionary.macroNamespace.path, name, .macro, node.macroName)
        }
        return .visitChildren
    }

    override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
}
