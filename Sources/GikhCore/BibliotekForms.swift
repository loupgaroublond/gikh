// Internal: W07.1's form check (BG §11) and W07.3's derivation of dictionary 2 from ביבליאטעק
// sources (BG §9.4). swift-syntax types never leave this file.

import SwiftParser
import SwiftParserDiagnostics
import SwiftSyntax

enum BibliotekForms {

    // MARK: Form check (BG §11)

    static func violations(in source: SourceText) -> [FormViolation] {
        let tree = Parser.parse(source: source.text)
        let converter = SourceLocationConverter(fileName: source.file, tree: tree)
        if let first = ParseDiagnosticsGenerator.diagnostics(for: tree).min(by: { $0.position < $1.position }) {
            let line = converter.location(for: first.position).line
            let lines = source.text.split(separator: "\n", omittingEmptySubsequences: false)
            let excerpt = line - 1 < lines.count ? String(lines[line - 1]).trimmingWhitespace() : ""
            return [FormViolation(kind: .other, location: SourceLocation(file: source.file, line: line), excerpt: excerpt)]
        }
        var result: [FormViolation] = []
        func add(_ kind: FormViolation.Kind, _ node: some SyntaxProtocol) {
            let line = converter.location(for: node.positionAfterSkippingLeadingTrivia).line
            let excerpt = String(node.trimmedDescription.split(separator: "\n", omittingEmptySubsequences: false).first ?? "")
                .trimmingWhitespace()
            result.append(FormViolation(kind: kind, location: SourceLocation(file: source.file, line: line), excerpt: excerpt))
        }
        for item in tree.statements {
            guard case .decl(let decl) = item.item else {
                add(.other, item)
                continue
            }
            if decl.is(ImportDeclSyntax.self) { continue }
            if let ext = decl.as(ExtensionDeclSyntax.self) {
                for member in ext.memberBlock.members {
                    if let kind = memberViolation(member.decl, topLevel: false) { add(kind, member.decl) }
                }
                continue
            }
            if let kind = memberViolation(decl, topLevel: true) { add(kind, decl) }
        }
        return result
    }

    /// The violation of one declaration at top level or in an extension, or nil.
    static func memberViolation(_ decl: DeclSyntax, topLevel: Bool) -> FormViolation.Kind? {
        // Task 0227 (BG §11): a top-level public macro that names the implementation of one of the
        // five SDK macros (``BibliotekMacros/implementations``) is a wrapper form; any other is not.
        if let macro = decl.as(MacroDeclSyntax.self), topLevel, isDeclarableMacro(macro) { return nil }
        if decl.is(StructDeclSyntax.self) || decl.is(ClassDeclSyntax.self) || decl.is(EnumDeclSyntax.self)
            || decl.is(ActorDeclSyntax.self) || decl.is(ProtocolDeclSyntax.self) || decl.is(MacroDeclSyntax.self)
        {
            return .typeDeclaration
        }
        if decl.is(DeinitializerDeclSyntax.self) || decl.is(OperatorDeclSyntax.self)
            || decl.is(PrecedenceGroupDeclSyntax.self)
        {
            return .storage
        }
        if let alias = decl.as(TypeAliasDeclSyntax.self) {
            return isPublic(alias.modifiers) ? nil : .other
        }
        if let function = decl.as(FunctionDeclSyntax.self) {
            guard isPublic(function.modifiers) else { return .other }
            guard isTransparent(function.attributes), let body = function.body,
                let read = forwardingRead(body), read.values == ownValues(function.signature.parameterClause, isSubscript: false)
            else {
                return .notForwarding
            }
            return nil
        }
        if let initializer = decl.as(InitializerDeclSyntax.self), !topLevel {
            guard isPublic(initializer.modifiers) else { return .other }
            guard isTransparent(initializer.attributes), let body = initializer.body,
                let read = forwardingRead(body), read.isInit,
                read.values == ownValues(initializer.signature.parameterClause, isSubscript: false)
            else { return .notForwarding }
            return nil
        }
        if let variable = decl.as(VariableDeclSyntax.self) {
            if variable.bindingSpecifier.text == "let" { return .storage }
            if variable.bindings.contains(where: { $0.accessorBlock == nil }) { return .storage }
            guard isPublic(variable.modifiers) else { return .other }
            for binding in variable.bindings where !accessorsForward(binding.accessorBlock, values: nil) { return .notForwarding }
            return nil
        }
        if let subscriptDecl = decl.as(SubscriptDeclSyntax.self), !topLevel {
            guard isPublic(subscriptDecl.modifiers) else { return .other }
            let values = ownValues(subscriptDecl.parameterClause, isSubscript: true)
            return accessorsForward(subscriptDecl.accessorBlock, values: values) ? nil : .notForwarding
        }
        return .other
    }

    static func isPublic(_ modifiers: DeclModifierListSyntax) -> Bool {
        modifiers.contains { $0.name.text == "public" && $0.detail == nil }
    }

    /// Task 0227: `public macro … = #externalMacro(module: "M", type: "T")` with `M`, `T` one of the
    /// five implementations.
    static func isDeclarableMacro(_ macro: MacroDeclSyntax) -> Bool {
        guard isPublic(macro.modifiers), let expansion = macro.definition?.value.as(MacroExpansionExprSyntax.self),
            expansion.macroName.text == "externalMacro", expansion.arguments.count == 2
        else { return false }
        var values: [String: String] = [:]
        for argument in expansion.arguments {
            guard let label = argument.label?.text, let literal = argument.expression.as(StringLiteralExprSyntax.self),
                literal.segments.count == 1, let segment = literal.segments.first?.as(StringSegmentSyntax.self)
            else { return false }
            values[label] = segment.content.text
        }
        return BibliotekMacros.isDeclarable(module: values["module"], type: values["type"])
    }

    static func isTransparent(_ attributes: AttributeListSyntax) -> Bool {
        attributes.contains { $0.as(AttributeSyntax.self).map { InterfaceReading.fragment($0.attributeName) == "_transparent" } ?? false }
    }

    /// Every accessor is `get` or `set`, `@_transparent`, and forwards, its call passing exactly
    /// `values` (nil: a property's accessor, which passes no argument).
    static func accessorsForward(_ block: AccessorBlockSyntax?, values: [String]?) -> Bool {
        guard let block, case .accessors(let list) = block.accessors, !list.isEmpty else { return false }
        for accessor in list {
            guard isTransparent(accessor.attributes), let body = accessor.body else { return false }
            switch accessor.accessorSpecifier.text {
            case "get":
                guard let read = forwardingRead(body), read.values == values else { return false }
            case "set":
                guard let write = forwardingWrite(body), write.values == values else { return false }
            case "_modify":
                guard let yielded = forwardingYield(body), yielded.values == values else { return false }
            default:
                return false
            }
        }
        return true
    }

    /// What a forwarding expression calls (BG §9.4).
    struct Forward {
        /// The module of a `M::E` receiver, nil for `self`, `Self` and implicit members.
        var module: String?
        /// The English name called (`count`, `init`, `subscript`, `leading`).
        var name: String
        /// The call's labels; nil for a property or a case without payload.
        var labels: [String]?
        var isInit = false
        /// Each argument's value as written (trimmed); nil when nothing is called.
        var values: [String]?
        var english: Signature { Signature(baseName: name, argumentLabels: labels) }
    }

    static func single(_ body: CodeBlockSyntax) -> ExprSyntax? {
        guard body.statements.count == 1, let item = body.statements.first, case .expr(let expr) = item.item else {
            return nil
        }
        return expr
    }

    static func stripEffects(_ expr: ExprSyntax) -> ExprSyntax {
        if let t = expr.as(TryExprSyntax.self) { return stripEffects(t.expression) }
        if let a = expr.as(AwaitExprSyntax.self) { return stripEffects(a.expression) }
        return expr
    }

    static func labels(_ arguments: LabeledExprListSyntax) -> [String] {
        arguments.map { $0.label.map { InterfaceReading.plain($0) } ?? "_" }
    }

    static func values(_ arguments: LabeledExprListSyntax) -> [String] {
        arguments.map { $0.expression.trimmedDescription }
    }

    /// D-0074 item 2: the argument values a forwarding call passes, from the wrapper's own
    /// parameter clause, as the generator writes them (`BibliotekEmitter.arguments`): the internal
    /// name (`p<i>` for `_`, backticks kept), `&` before an `inout` one, `repeat each ` before a pack
    /// expansion, `()` after an `@autoclosure`.
    static func ownValues(_ clause: FunctionParameterClauseSyntax, isSubscript: Bool) -> [String] {
        clause.parameters.enumerated().map { index, p in
            var name = (isSubscript && p.secondName == nil ? p.firstName : (p.secondName ?? p.firstName)).text
            if name == "_" || name.isEmpty { name = "p\(index)" }
            let type = InterfaceReading.fragment(p.type)
            return (type.hasPrefix("inout ") ? "&" : "") + (isPackExpansion(p.type) ? "repeat each " : "") + name
                + (type.contains("@autoclosure") ? "()" : "")
        }
    }

    static func isPackExpansion(_ type: TypeSyntax) -> Bool {
        if type.is(PackExpansionTypeSyntax.self) { return true }
        if let attributed = type.as(AttributedTypeSyntax.self) { return isPackExpansion(attributed.baseType) }
        return false
    }

    /// `self`, `Self` or nil for an implicit member; `.some(module)` for a module selector.
    static func isReceiver(_ expr: ExprSyntax?) -> Bool {
        guard let expr else { return true }
        // D-0058: a static member of a class forwards through its module-qualified type
        // (`Kit.Gadget.make(…)`), allowed only when it names the enclosing extension's type.
        if let member = expr.as(MemberAccessExprSyntax.self), member.base?.is(DeclReferenceExprSyntax.self) == true {
            var node = Syntax(expr).parent
            while let current = node, !current.is(ExtensionDeclSyntax.self) { node = current.parent }
            guard let ext = node?.as(ExtensionDeclSyntax.self) else { return false }
            let extended = ext.extendedType.trimmedDescription.replacingOccurrences(of: "::", with: ".")
            return member.trimmedDescription == extended
        }
        guard let reference = expr.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil else { return false }
        return reference.baseName.tokenKind == .keyword(.self) || reference.baseName.tokenKind == .keyword(.Self)
    }

    static func forwardingRead(_ body: CodeBlockSyntax) -> Forward? {
        if body.statements.count == 3 { return protocolStaticRead(body) }
        guard let expr = single(body) else { return nil }
        return forward(stripEffects(expr))
    }

    /// Task 0158: `yield &<forwarding access>`.
    static func forwardingYield(_ body: CodeBlockSyntax) -> Forward? {
        guard body.statements.count == 1, let item = body.statements.first, case .stmt(let stmt) = item.item,
            let statement = stmt.as(YieldStmtSyntax.self), case .single(let yielded) = statement.yieldedExpressions,
            let address = yielded.as(InOutExprSyntax.self), let forward = forward(address.expression), !forward.isInit
        else { return nil }
        if forward.labels != nil, forward.name != "subscript" { return nil }
        return forward
    }

    /// Task 0157: the three statements of a static wrapper in `extension P where Self == T`:
    /// `@_transparent func viaProtocol<S: P>(_ s: S) -> S[ where S.A == Self.A, …] { s }`,
    /// `let member = viaProtocol(.E)`, `return member`.
    static func protocolStaticRead(_ body: CodeBlockSyntax) -> Forward? {
        let items = Array(body.statements)
        guard items.count == 3, case .decl(let first) = items[0].item, let helper = first.as(FunctionDeclSyntax.self),
            case .decl(let second) = items[1].item, let binding = second.as(VariableDeclSyntax.self),
            case .stmt(let third) = items[2].item, let returned = third.as(ReturnStmtSyntax.self)
        else { return nil }
        // The enclosing extension: of a protocol, constrained `Self == T`.
        var node = Syntax(body).parent
        while let current = node, !current.is(ExtensionDeclSyntax.self) { node = current.parent }
        guard let ext = node?.as(ExtensionDeclSyntax.self),
            let requirements = ext.genericWhereClause?.requirements,
            requirements.contains(where: {
                $0.requirement.as(SameTypeRequirementSyntax.self)?.leftType.trimmedDescription == "Self"
            })
        else { return nil }
        // The helper.
        let parameters = helper.signature.parameterClause.parameters
        guard isTransparent(helper.attributes), helper.name.text == "viaProtocol", helper.modifiers.isEmpty,
            let generics = helper.genericParameterClause?.parameters, generics.count == 1, let generic = generics.first,
            generic.name.text == "S", generic.inheritedType?.trimmedDescription == ext.extendedType.trimmedDescription,
            parameters.count == 1, let parameter = parameters.first, parameter.firstName.text == "_",
            parameter.secondName?.text == "s", parameter.type.trimmedDescription == "S",
            helper.signature.effectSpecifiers == nil, helper.signature.returnClause?.type.trimmedDescription == "S",
            let helperBody = helper.body, let result = single(helperBody)?.as(DeclReferenceExprSyntax.self),
            result.baseName.text == "s"
        else { return nil }
        for requirement in helper.genericWhereClause?.requirements ?? [] {
            guard let same = requirement.requirement.as(SameTypeRequirementSyntax.self),
                let left = same.leftType.as(MemberTypeSyntax.self), let right = same.rightType.as(MemberTypeSyntax.self),
                left.baseType.trimmedDescription == "S", right.baseType.trimmedDescription == "Self",
                left.name.text == right.name.text
            else { return nil }
        }
        // `let member = viaProtocol(.E)`.
        guard binding.bindingSpecifier.text == "let", binding.attributes.isEmpty, binding.modifiers.isEmpty,
            binding.bindings.count == 1, let only = binding.bindings.first, only.typeAnnotation == nil,
            only.pattern.as(IdentifierPatternSyntax.self)?.identifier.text == "member",
            let value = only.initializer?.value, let call = stripEffects(value).as(FunctionCallExprSyntax.self),
            call.trailingClosure == nil,
            call.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text == "viaProtocol",
            call.arguments.count == 1, let argument = call.arguments.first, argument.label == nil
        else { return nil }
        guard returned.expression?.as(DeclReferenceExprSyntax.self)?.baseName.text == "member" else { return nil }
        // `.E` or `.E(<args>)`, an implicit member only.
        var memberExpr = argument.expression
        if let inner = memberExpr.as(FunctionCallExprSyntax.self) { memberExpr = inner.calledExpression }
        guard memberExpr.as(MemberAccessExprSyntax.self)?.base == nil, let forward = forward(argument.expression),
            !forward.isInit
        else { return nil }
        return forward
    }

    static func forward(_ expr: ExprSyntax) -> Forward? {
        if let call = expr.as(FunctionCallExprSyntax.self), call.trailingClosure == nil,
            call.additionalTrailingClosures.isEmpty
        {
            guard var callee = access(call.calledExpression) else { return nil }
            callee.labels = labels(call.arguments)
            callee.values = values(call.arguments)
            return callee
        }
        if let subscriptCall = expr.as(SubscriptCallExprSyntax.self) {
            guard isReceiver(subscriptCall.calledExpression) else { return nil }
            return Forward(module: nil, name: "subscript", labels: labels(subscriptCall.arguments),
                           values: values(subscriptCall.arguments))
        }
        return access(expr)
    }

    /// `self.E`, `Self.E`, `.E`, `M::E`.
    static func access(_ expr: ExprSyntax) -> Forward? {
        if let member = expr.as(MemberAccessExprSyntax.self) {
            guard isReceiver(member.base), member.declName.argumentNames == nil else { return nil }
            let name = member.declName.baseName.tokenKind == .keyword(.`init`) ? "init" : InterfaceReading.plain(member.declName.baseName)
            return Forward(module: nil, name: name, labels: nil, isInit: name == "init" && member.base != nil)
        }
        if let reference = expr.as(DeclReferenceExprSyntax.self), let selector = reference.moduleSelector,
            reference.argumentNames == nil
        {
            return Forward(module: selector.moduleName.text, name: InterfaceReading.plain(reference.baseName), labels: nil)
        }
        return nil
    }

    static func forwardingWrite(_ body: CodeBlockSyntax) -> Forward? {
        guard let expr = single(body) else { return nil }
        var target: ExprSyntax?
        var value: ExprSyntax?
        if let sequence = expr.as(SequenceExprSyntax.self), sequence.elements.count == 3 {
            let elements = Array(sequence.elements)
            guard elements[1].is(AssignmentExprSyntax.self) else { return nil }
            (target, value) = (elements[0], elements[2])
        } else if let infix = expr.as(InfixOperatorExprSyntax.self), infix.operator.is(AssignmentExprSyntax.self) {
            (target, value) = (infix.leftOperand, infix.rightOperand)
        }
        guard let target, let value, let reference = value.as(DeclReferenceExprSyntax.self),
            reference.baseName.text == "newValue"
        else { return nil }
        guard let forward = forward(target), !forward.isInit else { return nil }
        if forward.labels != nil, forward.name != "subscript" { return nil }
        return forward
    }

    // MARK: Derivation (BG §9.4)

    static func derive(from sources: [SourceText], config: BibliotekConfig) throws(BibliotekError) -> [DictionaryEntry] {
        var moduleEntries: [DictionaryEntry] = []
        var entries: [DictionaryEntry] = []
        var index: [String: Int] = [:]
        var targetsWithModule: Set<String> = []
        var trees: [(SourceText, SourceFileSyntax, SourceLocationConverter)] = []

        for source in sources {
            if let first = violations(in: source).first {
                throw .notAWrapperForm(first.location, description: "\(first.kind.rawValue): \(first.excerpt)")
            }
            let tree = Parser.parse(source: source.text)
            let converter = SourceLocationConverter(fileName: source.file, tree: tree)
            trees.append((source, tree, converter))
            let target = String(source.file.split(separator: "/", maxSplits: 1, omittingEmptySubsequences: false).first ?? "")
            for item in tree.statements {
                guard case .decl(let decl) = item.item, let importDecl = decl.as(ImportDeclSyntax.self),
                    importDecl.attributes.contains(where: {
                        $0.as(AttributeSyntax.self).map { InterfaceReading.fragment($0.attributeName) == "_exported" } ?? false
                    }),
                    let name = importDecl.path.first?.name.text,
                    let group = config.groups.first(where: { $0.modules.first == name })
                else { continue }
                guard !targetsWithModule.contains(target) else { continue }
                targetsWithModule.insert(target)
                moduleEntries.append(DictionaryEntry(
                    dictionary: .bibliotek, namespace: BibliotekDictionary.moduleNamespace,
                    english: Signature(baseName: group.english, argumentLabels: nil),
                    yiddish: Signature(baseName: target, argumentLabels: nil),
                    location: SourceLocation(file: source.file, line: converter.location(for: decl.positionAfterSkippingLeadingTrivia).line)))
            }
        }

        var seenShapes: Set<String> = []
        for (source, tree, converter) in trees {
            func location(_ node: some SyntaxProtocol) -> SourceLocation {
                SourceLocation(file: source.file, line: converter.location(for: node.positionAfterSkippingLeadingTrivia).line)
            }
            func fail(_ node: some SyntaxProtocol, _ description: String) -> BibliotekError {
                .notAWrapperForm(location(node), description: description)
            }
            func group(_ module: String, _ node: some SyntaxProtocol) throws(BibliotekError) -> String {
                guard let english = config.group(ofModule: module)?.english else {
                    throw fail(node, "module \(module) is in no group")
                }
                return english
            }
            func add(_ namespace: String, _ english: Signature, _ yiddish: Signature, _ node: some SyntaxProtocol) throws(BibliotekError) {
                // D-0057 item 2: the same declaration twice (ownership words, module qualification and
                // the added attribute aside) is refused.
                if !seenShapes.insert(namespace + "|" + shape(of: node)).inserted {
                    throw fail(node, "repeated declaration")
                }
                let key = namespace + " " + english.text
                if let i = index[key] {
                    let first = entries[i].yiddish
                    guard BibliotekRules.sameScalars(first.text, yiddish.text) else {
                        throw .twoYiddishNames(namespace: Namespace(namespace), english: english, first: first, second: yiddish)
                    }
                    return
                }
                index[key] = entries.count
                entries.append(DictionaryEntry(
                    dictionary: .bibliotek, namespace: Namespace(namespace), english: english, yiddish: yiddish,
                    location: location(node)))
            }
            for item in tree.statements {
                guard case .decl(let decl) = item.item, !decl.is(ImportDeclSyntax.self) else { continue }
                // Task 0227: a macro is dictionary 5's business, not dictionary 2's (BG §12).
                if decl.is(MacroDeclSyntax.self) { continue }
                if let ext = decl.as(ExtensionDeclSyntax.self) {
                    guard let (module, path) = selected(ext.extendedType) else {
                        throw fail(ext, "the extended type is not written M::T")
                    }
                    let namespace = try group(module, ext) + "." + path.joined(separator: ".")
                    for member in ext.memberBlock.members {
                        let (english, yiddish) = try names(member.decl, failing: fail)
                        try add(namespace, english.signature, yiddish, member.decl)
                    }
                    continue
                }
                if let alias = decl.as(TypeAliasDeclSyntax.self) {
                    guard let (module, path) = selected(alias.initializer.value), path.count == 1 else {
                        throw fail(alias, "the type alias does not name M::E")
                    }
                    try add(try group(module, alias), Signature(baseName: path[0], argumentLabels: nil),
                            Signature(baseName: InterfaceReading.plain(alias.name), argumentLabels: nil), alias)
                    continue
                }
                let (english, yiddish) = try names(decl, failing: fail)
                guard let module = english.module else { throw fail(decl, "a top-level wrapper calls M::E") }
                try add(try group(module, decl), english.signature, yiddish, decl)
            }
        }
        return moduleEntries + entries
    }

    /// A declaration's text for detecting a repeat: tokens with single spaces, without
    /// `@available` and `@_disfavoredOverload` attributes, ownership words, or `M::` selectors.
    static func shape(of node: some SyntaxProtocol) -> String {
        var words: [String] = []
        var skipAttribute = false
        var depth = 0
        let tokens = Array(node.tokens(viewMode: .sourceAccurate))
        var i = 0
        while i < tokens.count {
            let t = tokens[i].text
            if skipAttribute {
                if t == "(" { depth += 1 } else if t == ")" { depth -= 1; if depth == 0 { skipAttribute = false } }
                i += 1
                continue
            }
            if t == "@", i + 1 < tokens.count, ["available", "_disfavoredOverload"].contains(tokens[i + 1].text) {
                let hasArguments = i + 2 < tokens.count && tokens[i + 2].text == "(" && tokens[i + 1].text == "available"
                i += 2
                if hasArguments { skipAttribute = true }
                continue
            }
            if ["__shared", "__owned", "borrowing", "consuming"].contains(t) { i += 1; continue }
            if i + 1 < tokens.count, tokens[i + 1].text == "::" { i += 2; continue }
            words.append(t)
            i += 1
        }
        // Overloads in extensions with different constraints are different declarations.
        var parent = Syntax(node).parent
        while let current = parent, !current.is(ExtensionDeclSyntax.self) { parent = current.parent }
        let constraints = parent?.as(ExtensionDeclSyntax.self)?.genericWhereClause?.trimmedDescription ?? ""
        return constraints + " | " + words.joined(separator: " ")
    }

    /// `M::T[.U…]` (module selector on the first component; later selectors ignored).
    static func selected(_ type: TypeSyntax) -> (String, [String])? {
        var components: [String] = []
        var current: TypeSyntax? = type
        var module: String?
        while let node = current {
            if let identifier = node.as(IdentifierTypeSyntax.self) {
                components.insert(InterfaceReading.plain(identifier.name), at: 0)
                module = identifier.moduleSelector?.moduleName.text
                current = nil
            } else if let member = node.as(MemberTypeSyntax.self) {
                components.insert(InterfaceReading.plain(member.name), at: 0)
                current = member.baseType
            } else {
                return nil
            }
        }
        guard let module, !components.isEmpty else { return nil }
        return (module, components)
    }

    /// The English (from the forwarding expression, with the module of an `M::E` call) and the
    /// Yiddish signature (from the declaration) of one wrapper declaration.
    static func names(
        _ decl: DeclSyntax, failing fail: (DeclSyntax, String) -> BibliotekError
    ) throws(BibliotekError) -> (english: (module: String?, signature: Signature), yiddish: Signature) {
        func yiddishLabels(_ clause: FunctionParameterClauseSyntax, isSubscript: Bool) -> [String] {
            clause.parameters.map { p in
                if isSubscript, p.secondName == nil { return "_" }
                return InterfaceReading.plain(p.firstName)
            }
        }
        if let alias = decl.as(TypeAliasDeclSyntax.self) {
            var type = alias.initializer.value
            if let attributed = type.as(AttributedTypeSyntax.self) { type = attributed.baseType }
            let english: String
            if let member = type.as(MemberTypeSyntax.self) {
                english = InterfaceReading.plain(member.name)
            } else if let identifier = type.as(IdentifierTypeSyntax.self) {
                english = InterfaceReading.plain(identifier.name)
            } else {
                throw fail(decl, "the type alias does not name a type")
            }
            return ((nil, Signature(baseName: english, argumentLabels: nil)),
                    Signature(baseName: InterfaceReading.plain(alias.name), argumentLabels: nil))
        }
        if let function = decl.as(FunctionDeclSyntax.self), let body = function.body, let forward = forwardingRead(body) {
            return ((forward.module, forward.english),
                    Signature(baseName: InterfaceReading.plain(function.name),
                              argumentLabels: yiddishLabels(function.signature.parameterClause, isSubscript: false)))
        }
        if let initializer = decl.as(InitializerDeclSyntax.self), let body = initializer.body,
            let forward = forwardingRead(body), forward.isInit
        {
            return ((nil, forward.english),
                    Signature(baseName: "", argumentLabels: yiddishLabels(initializer.signature.parameterClause, isSubscript: false)))
        }
        if let variable = decl.as(VariableDeclSyntax.self), variable.bindings.count == 1,
            let binding = variable.bindings.first, let pattern = binding.pattern.as(IdentifierPatternSyntax.self),
            let getter = getterBody(binding.accessorBlock), let forward = forwardingRead(getter), forward.labels == nil
        {
            return ((forward.module, forward.english),
                    Signature(baseName: InterfaceReading.plain(pattern.identifier), argumentLabels: nil))
        }
        if let subscriptDecl = decl.as(SubscriptDeclSyntax.self), let getter = getterBody(subscriptDecl.accessorBlock),
            let forward = forwardingRead(getter), forward.name == "subscript"
        {
            return ((nil, forward.english),
                    Signature(baseName: "subscript",
                              argumentLabels: yiddishLabels(subscriptDecl.parameterClause, isSubscript: true)))
        }
        throw fail(decl, "not a wrapper form")
    }

    static func getterBody(_ block: AccessorBlockSyntax?) -> CodeBlockSyntax? {
        guard let block, case .accessors(let list) = block.accessors else { return nil }
        return list.first { $0.accessorSpecifier.text == "get" }?.body
    }
}

extension String {
    func trimmingWhitespace() -> String {
        var s = Substring(self)
        while let c = s.first, c == " " || c == "\t" { s.removeFirst() }
        while let c = s.last, c == " " || c == "\t" || c == "\r" { s.removeLast() }
        return String(s)
    }
}
