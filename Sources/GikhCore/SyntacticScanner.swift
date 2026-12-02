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
                declared: declarations.names, ownStatics: declarations.ownStatics,
                ownInitializers: declarations.initializers,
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

    /// The key of an initializer of `type` with the argument labels `labels` (`_` for none).
    static func initializerKey(type: String, labels: [String]) -> String {
        type + "\u{0}" + labels.joined(separator: ":")
    }

    static func isCapitalized(_ text: String) -> Bool {
        text.unicodeScalars.first.map(HebrewText.isASCIIUpper) ?? false
    }
}

/// Every name the project declares: types, functions, properties, cases, parameters, locals.
private final class DeclaredNames: SyntaxVisitor {
    var names: Set<String> = []
    /// The initializers the project declares in extensions, as ``SyntacticScanner/initializerKey(type:labels:)``.
    var initializers: Set<String> = []

    /// `extension T { init(a:b:) }`: a call `T(a:b:)` is the program's own (task 0130). `T` is
    /// the extended type without module qualification or generic arguments; sugar stands for
    /// its type as in a call (`extension [Int]` → `Array`).
    override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
        guard let type = Self.extendedName(node.extendedType) else { return .visitChildren }
        for member in node.memberBlock.members {
            guard let initializer = member.decl.as(InitializerDeclSyntax.self) else { continue }
            let labels = initializer.signature.parameterClause.parameters.map { SyntacticScanner.name($0.firstName) }
            initializers.insert(SyntacticScanner.initializerKey(type: type, labels: labels))
        }
        return .visitChildren
    }

    /// The static members declared directly in extensions (also inside `#if`): the extended type
    /// (nil when it has no plain name) and the member's name.
    private var extensionStatics: [(type: String?, name: String)] = []
    /// The structs, enums, classes and actors the project declares.
    private var concreteTypes: Set<String> = []

    /// The names that hide `T.name` on a framework type `T` (task 0141): the `static` or `class`
    /// functions and properties of extensions of anything but the project's own concrete types,
    /// that is, of a framework type or of a protocol a framework type may be reached through.
    /// By name: syntax cannot tell which framework type an extension of another one, or of a
    /// protocol, reaches (D-0110).
    var ownStatics: Set<String> {
        Set(extensionStatics.filter { item in item.type.map { !concreteTypes.contains($0) } ?? true }.map(\.name))
    }

    private func addStatics(_ node: some SyntaxProtocol, _ modifiers: DeclModifierListSyntax, _ names: [TokenSyntax]) {
        guard modifiers.contains(where: { $0.name.tokenKind == .keyword(.static) || $0.name.tokenKind == .keyword(.class) })
        else { return }
        var parent = node.parent
        while let current = parent {
            if let owner = current.as(ExtensionDeclSyntax.self) {
                let type = Self.extendedName(owner.extendedType)
                for name in names { extensionStatics.append((type, SyntacticScanner.name(name))) }
                return
            }
            // A member of a type nested in the extension, or a local, is not the extension's.
            if current.is(StructDeclSyntax.self) || current.is(ClassDeclSyntax.self) || current.is(EnumDeclSyntax.self)
                || current.is(ActorDeclSyntax.self) || current.is(ProtocolDeclSyntax.self)
                || current.is(CodeBlockSyntax.self) || current.is(ClosureExprSyntax.self)
            {
                return
            }
            parent = current.parent
        }
    }

    private func addType(_ token: TokenSyntax) {
        add(token)
        concreteTypes.insert(SyntacticScanner.name(token))
        addNestedType(token)
    }

    /// A type or typealias declared directly in an extension (also inside `#if`) is reached as
    /// `T.Name`, as a static member is (task 0164). One nested deeper, or a local one, is not.
    private func addNestedType(_ token: TokenSyntax) {
        var parent = token.parent?.parent
        while let current = parent {
            if let owner = current.as(ExtensionDeclSyntax.self) {
                extensionStatics.append((Self.extendedName(owner.extendedType), SyntacticScanner.name(token)))
                return
            }
            guard current.is(MemberBlockSyntax.self) || current.is(MemberBlockItemListSyntax.self)
                || current.is(MemberBlockItemSyntax.self) || current.is(IfConfigDeclSyntax.self)
                || current.is(IfConfigClauseListSyntax.self) || current.is(IfConfigClauseSyntax.self)
            else { return }
            parent = current.parent
        }
    }

    /// Every identifier a binding pattern declares: `a`, `(a, b)`, `(a, (b, c))`.
    private static func identifiers(_ pattern: PatternSyntax) -> [TokenSyntax] {
        if let identifier = pattern.as(IdentifierPatternSyntax.self) { return [identifier.identifier] }
        if let tuple = pattern.as(TuplePatternSyntax.self) { return tuple.elements.flatMap { identifiers($0.pattern) } }
        return []
    }

    override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
        addStatics(node, node.modifiers, node.bindings.flatMap { Self.identifiers($0.pattern) })
        return .visitChildren
    }

    private static func extendedName(_ type: TypeSyntax) -> String? {
        if let identifier = type.as(IdentifierTypeSyntax.self) { return SyntacticScanner.name(identifier.name) }
        if let member = type.as(MemberTypeSyntax.self) { return SyntacticScanner.name(member.name) }
        if type.is(ArrayTypeSyntax.self) { return "Array" }
        if type.is(DictionaryTypeSyntax.self) { return "Dictionary" }
        if type.is(OptionalTypeSyntax.self) { return "Optional" }
        return nil
    }

    private func add(_ token: TokenSyntax?) {
        guard let token else { return }
        let text = SyntacticScanner.name(token)
        if text != "_" { names.insert(text) }
    }

    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind { addType(node.name); return .visitChildren }
    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind { addType(node.name); return .visitChildren }
    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind { addType(node.name); return .visitChildren }
    override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind { add(node.name); return .visitChildren }
    override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind { addType(node.name); return .visitChildren }
    override func visit(_ node: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name)
        addNestedType(node.name)
        return .visitChildren
    }
    override func visit(_ node: AssociatedTypeDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name)
        return .visitChildren
    }
    override func visit(_ node: MacroDeclSyntax) -> SyntaxVisitorContinueKind { add(node.name); return .visitChildren }
    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name)
        addStatics(node, node.modifiers, [node.name])
        return .visitChildren
    }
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
    let ownStatics: Set<String>
    let ownInitializers: Set<String>
    let converter: SourceLocationConverter
    var uses: [Use] = []

    private static let excluded: Set<String> = ["self", "Self", "super", "init", "Type", "Protocol", "_"]

    init(declared: Set<String>, ownStatics: Set<String>, ownInitializers: Set<String>, converter: SourceLocationConverter) {
        self.declared = declared
        self.ownStatics = ownStatics
        self.ownInitializers = ownInitializers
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

    /// Type sugar written as an expression (D-0083 item 2, D-0090 item 1): the type it stands
    /// for, `Array` for `[T]`, `Dictionary` for `[K: V]`, `Optional` for `T?`, and its first
    /// token. Nil unless every name inside is spelled like a type, so an array literal of values
    /// (`[one]`, `[.red]`, `[1]`) is not sugar.
    private func sugar(_ expression: ExprSyntax?) -> (name: String, token: TokenSyntax)? {
        guard let expression, let token = expression.firstToken(viewMode: .sourceAccurate) else { return nil }
        if let type = expression.as(TypeExprSyntax.self) {
            if type.type.is(ArrayTypeSyntax.self) { return ("Array", token) }
            if type.type.is(DictionaryTypeSyntax.self) { return ("Dictionary", token) }
            if type.type.is(OptionalTypeSyntax.self) { return ("Optional", token) }
            return nil
        }
        guard isTypeExpression(expression) else { return nil }
        if expression.is(ArrayExprSyntax.self) { return ("Array", token) }
        if expression.is(DictionaryExprSyntax.self) { return ("Dictionary", token) }
        if expression.is(OptionalChainingExprSyntax.self) { return ("Optional", token) }
        return nil
    }

    /// True if `expression` reads as a type: a capitalized name (also specialized, or a member
    /// of one), or sugar or a tuple of such.
    private func isTypeExpression(_ expression: ExprSyntax) -> Bool {
        if let reference = expression.as(DeclReferenceExprSyntax.self) {
            return reference.argumentNames == nil && SyntacticScanner.isCapitalized(SyntacticScanner.name(reference.baseName))
        }
        if expression.is(TypeExprSyntax.self) { return true }
        if let specialization = expression.as(GenericSpecializationExprSyntax.self) {
            return isTypeExpression(specialization.expression)
        }
        if let access = expression.as(MemberAccessExprSyntax.self) {
            guard let base = access.base, access.declName.argumentNames == nil else { return false }
            return SyntacticScanner.isCapitalized(SyntacticScanner.name(access.declName.baseName)) && isTypeExpression(base)
        }
        if let array = expression.as(ArrayExprSyntax.self) {
            return array.elements.count == 1 && isTypeExpression(array.elements.first!.expression)
        }
        if let dictionary = expression.as(DictionaryExprSyntax.self) {
            guard case .elements(let elements) = dictionary.content, elements.count == 1, let element = elements.first else {
                return false
            }
            return isTypeExpression(element.key) && isTypeExpression(element.value)
        }
        if let optional = expression.as(OptionalChainingExprSyntax.self) { return isTypeExpression(optional.expression) }
        if let tuple = expression.as(TupleExprSyntax.self) {
            return tuple.elements.allSatisfy { isTypeExpression($0.expression) }
        }
        return false
    }

    /// Records the type names inside an expression that ``isTypeExpression(_:)`` accepts, as a
    /// type position would (`?` `T` `type`; `?.A` `B` `type` for a member).
    private func recordTypeNames(_ expression: ExprSyntax) {
        if let reference = expression.as(DeclReferenceExprSyntax.self) {
            let name = SyntacticScanner.name(reference.baseName)
            if isUsable(name) { record("?", name, .type, reference.baseName) }
        } else if let type = expression.as(TypeExprSyntax.self) {
            walk(type.type)
        } else if let specialization = expression.as(GenericSpecializationExprSyntax.self) {
            recordTypeNames(specialization.expression)
            walk(specialization.genericArgumentClause)
        } else if let access = expression.as(MemberAccessExprSyntax.self), let base = access.base {
            var components: [String] = []
            var current: ExprSyntax? = base
            while let node = current {
                if let member = node.as(MemberAccessExprSyntax.self) {
                    components.insert(SyntacticScanner.name(member.declName.baseName), at: 0)
                    current = member.base
                } else if let specialization = node.as(GenericSpecializationExprSyntax.self) {
                    current = specialization.expression
                } else if let reference = node.as(DeclReferenceExprSyntax.self) {
                    components.insert(SyntacticScanner.name(reference.baseName), at: 0)
                    current = nil
                } else {
                    components = []
                    current = nil
                }
            }
            let name = SyntacticScanner.name(access.declName.baseName)
            if let first = components.first, isUsable(first), ToolingText.isIdentifier(name) {
                record("?." + components.joined(separator: "."), name, .type, access.declName.baseName)
            }
            recordTypeNames(base)
        } else if let array = expression.as(ArrayExprSyntax.self) {
            for element in array.elements { recordTypeNames(element.expression) }
        } else if let dictionary = expression.as(DictionaryExprSyntax.self), case .elements(let elements) = dictionary.content {
            for element in elements {
                recordTypeNames(element.key)
                recordTypeNames(element.value)
            }
        } else if let optional = expression.as(OptionalChainingExprSyntax.self) {
            recordTypeNames(optional.expression)
        } else if let tuple = expression.as(TupleExprSyntax.self) {
            for element in tuple.elements { recordTypeNames(element.expression) }
        }
    }

    /// `?.T` `init(<labels>)` `init`, unless an extension of `T` in the project declares an
    /// initializer with exactly these labels: that one is the program's own (task 0130).
    private func recordInitializer(_ type: String, _ labels: [String], _ token: TokenSyntax) {
        if ownInitializers.contains(SyntacticScanner.initializerKey(type: type, labels: labels)) { return }
        record("?." + type, signature("init", labels), .initializer, token)
    }

    /// True if a member `name` of a framework type gets a row: not when the project declares a
    /// static member of that name in an extension of a type that is not its own (tasks 0130 and
    /// 0141). A stored property, local or parameter of the same name hides nothing.
    private func isFrameworkMember(_ name: String) -> Bool {
        ToolingText.isIdentifier(name) && !name.hasPrefix("$") && !ownStatics.contains(name)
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
                    recordInitializer(name, callLabels, reference.baseName)
                }
            } else if isUsable(name) {
                record("?", signature(name, callLabels), .function, reference.baseName)
            }
        } else if let sugared = sugar(callee) {
            // `[T](…)`, `[K: V](…)`, `T?(…)`: the initializer of the type the sugar stands for,
            // under its spelled-out name so the manifest lookup matches (D-0090 item 1). No type
            // row for `Array` itself: Mode B never spells that name (D-0090 item 2).
            recordInitializer(sugared.name, callLabels, sugared.token)
            recordTypeNames(callee)
        } else if let access = callee.as(MemberAccessExprSyntax.self), SyntacticScanner.name(access.declName.baseName) == "init",
            let sugared = sugar(access.base)
        {
            // `[T].init(…)`.
            recordInitializer(sugared.name, callLabels, access.declName.baseName)
            if let base = access.base { recordTypeNames(base) }
        } else if let access = callee.as(MemberAccessExprSyntax.self) {
            let member = SyntacticScanner.name(access.declName.baseName)
            let accessBase = unspecialized(access.base)
            if let type = frameworkType(accessBase) {
                record("?", type.name, .type, type.token)
                if member == "init" {
                    recordInitializer(type.name, callLabels, access.declName.baseName)
                } else if isFrameworkMember(member) {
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
            if !Self.excluded.contains(member), isFrameworkMember(member) {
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
