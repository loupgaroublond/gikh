// Internal: B→C's requirement fallbacks decided by dictionary 2 (docs/b-to-c.md §4.8 to §4.10; W09
// P7, task 0092; D-0082 items 1, 3, 4): whole signatures with their argument labels, protocol
// refinement through the manifest's `parents:`, the uses of a renamed property that the per-target
// prepass found (``TargetFacts``), and associated types in `where` clauses. swift-syntax types
// never appear in the public API.

import SwiftSyntax

/// Dictionary 2's protocol requirements and the fallback table, indexed for B→C and the prepass.
struct RequirementIndex {
    typealias Scalars = [Unicode.Scalar]

    /// A Yiddish type name (`״בליק`) → the namespaces of the manifest types with that name.
    private var typeNamespaces: [Scalars: [String]] = [:]
    /// A protocol's namespace → its parents' namespaces.
    private var parents: [String: [String]] = [:]
    /// A protocol's namespace → its requirement entries, associated types included.
    private var requirements: [String: [ManifestEntry]] = [:]
    /// The Yiddish name of an associated type → the English names the manifest gives it.
    private var associatedTypes: [Scalars: [String]] = [:]
    /// The manifest's task for the class `requirement`.
    private var manifestTask = ""
    private var table: [FallbackEntry]

    init(dictionaries: ModeCDictionaries) {
        table = dictionaries.fallbacks.entries.filter { $0.kind == .requirement }
        guard let manifest = dictionaries.bibliotek else { return }
        manifestTask = manifest.fallbackTasks[.requirement] ?? ""
        for entry in manifest.entries {
            if entry.kind == .type, entry.yiddish.argumentLabels == nil {
                let namespace = entry.namespace.path + "." + entry.english.baseName
                typeNamespaces[Array(entry.yiddish.baseName.unicodeScalars), default: []].append(namespace)
                if !entry.parents.isEmpty { parents[namespace, default: []] += entry.parents.map(\.path) }
            }
            guard entry.fallback.contains(.requirement) else { continue }
            requirements[entry.namespace.path, default: []].append(entry)
            if entry.kind == .type {
                let key = Array(entry.yiddish.baseName.unicodeScalars)
                if !(associatedTypes[key] ?? []).contains(entry.english.baseName) {
                    associatedTypes[key, default: []].append(entry.english.baseName)
                }
            }
        }
    }

    var task: String { manifestTask }

    /// The namespaces of the manifest protocols among `inherited` (the names a declaration lists),
    /// with every protocol reached through `parents:`, each once, in order of discovery. A name
    /// the program declares itself is the program's and reaches nothing.
    func reached(from inherited: [Scalars], declaredTypes: Set<Scalars>) -> [String] {
        var result: [String] = []
        var seen = Set<String>()
        var queue = inherited.filter { !declaredTypes.contains($0) }.flatMap { typeNamespaces[$0] ?? [] }
        while !queue.isEmpty {
            let namespace = queue.removeFirst()
            guard seen.insert(namespace).inserted else { continue }
            result.append(namespace)
            queue += parents[namespace] ?? []
        }
        return result
    }

    /// The English signature of the requirement that a member with this kind and Yiddish signature
    /// witnesses in a declaration that lists `inherited`; nil when there is none or the candidates
    /// disagree.
    func witnessed(
        kind: DeclarationKind, signature: Scalars, inherited: [Scalars], declaredTypes: Set<Scalars>
    ) -> Signature? {
        let candidates = reached(from: inherited, declaredTypes: declaredTypes)
            .flatMap { requirements[$0] ?? [] }
            .filter { $0.kind == kind && $0.yiddish.text.unicodeScalars.elementsEqual(signature) }
        guard let first = candidates.first,
            candidates.allSatisfy({ HebrewText.sameScalars($0.english.text, first.english.text) })
        else { return nil }
        return first.english
    }

    /// The fallback-table entries that W04's base-name rule (§4.2) applies for the listed protocol
    /// `name`. Dictionary 2 decides for its own protocols (§4.8): a protocol the file declares
    /// itself gets nothing, and a member dictionary 2 records as that protocol's requirement is
    /// left to the signature rule.
    func tableEntries(_ entries: [FallbackEntry], forProtocol name: Scalars, declaredTypes: Set<Scalars>) -> [FallbackEntry] {
        let listed = entries.filter { $0.kind == .requirement && $0.protocolName.unicodeScalars.elementsEqual(name) }
        guard !listed.isEmpty, let namespaces = typeNamespaces[name] else { return listed }
        if declaredTypes.contains(name) { return [] }
        let decided = namespaces.flatMap { requirements[$0] ?? [] }
        return listed.filter { entry in
            !decided.contains { HebrewText.sameScalars($0.yiddish.baseName, entry.member) }
        }
    }

    /// The properties B→C writes in English in a type that lists `inherited` (over all its
    /// declarations): Yiddish name → English name, from dictionary 2's `var` requirements reached
    /// with parents, then from the fallback table's entries for the listed protocols.
    func properties(inherited: [Scalars], declaredTypes: Set<Scalars>) -> [Scalars: String] {
        var result: [Scalars: String] = [:]
        var conflicting = Set<Scalars>()
        for namespace in reached(from: inherited, declaredTypes: declaredTypes) {
            for entry in requirements[namespace] ?? [] where entry.kind == .variable {
                let key = Array(entry.yiddish.baseName.unicodeScalars)
                if let known = result[key], !HebrewText.sameScalars(known, entry.english.baseName) { conflicting.insert(key) }
                if result[key] == nil { result[key] = entry.english.baseName }
            }
        }
        for key in conflicting { result[key] = nil }
        for name in inherited {
            for entry in tableEntries(table, forProtocol: name, declaredTypes: declaredTypes) {
                let key = Array(entry.member.unicodeScalars)
                if result[key] == nil, !conflicting.contains(key) { result[key] = entry.englishMember }
            }
        }
        return result
    }

    /// The task of a property the prepass recorded: the manifest's requirement task, else the task
    /// of the table entry that names the pair.
    func task(ofProperty yiddish: Scalars, english: String) -> String {
        if !manifestTask.isEmpty { return manifestTask }
        return table.first {
            $0.member.unicodeScalars.elementsEqual(yiddish) && HebrewText.sameScalars($0.englishMember, english)
        }?.task ?? ""
    }

    /// The English name of the associated type whose Yiddish name is `name`, when dictionary 2
    /// gives exactly one.
    func associatedType(_ name: Scalars) -> String? {
        guard let english = associatedTypes[name], english.count == 1 else { return nil }
        return english[0]
    }
}

/// A type declaration or an extension with its member block.
struct ModeCTypeBlock {
    typealias Scalars = [Unicode.Scalar]

    /// The type as written in Mode B; a nested type as its path joined with `.`.
    var path: String
    var isExtension: Bool
    var isStruct: Bool
    /// The names the inheritance clause lists, as Mode B scalars (a qualified name by its last
    /// component; the parts of a composition each).
    var inherited: [Scalars]
    var block: MemberBlockSyntax

    /// The declarations directly in the block, also inside `#if` clauses at any depth.
    var members: [DeclSyntax] {
        var result: [DeclSyntax] = []
        func visit(_ items: MemberBlockItemListSyntax) {
            for item in items {
                if let ifConfig = item.decl.as(IfConfigDeclSyntax.self) {
                    for clause in ifConfig.clauses {
                        if case .decls(let decls)? = clause.elements { visit(decls) }
                    }
                } else {
                    result.append(item.decl)
                }
            }
        }
        visit(block.members)
        return result
    }

    /// The name tokens of the `let`/`var` bindings with an identifier pattern directly in the block.
    var properties: [TokenSyntax] {
        members.flatMap { member -> [TokenSyntax] in
            guard let variable = member.as(VariableDeclSyntax.self) else { return [] }
            return variable.bindings.compactMap { $0.pattern.as(IdentifierPatternSyntax.self)?.identifier }
        }
    }

    var declaresInitializer: Bool { members.contains { $0.is(InitializerDeclSyntax.self) } }

    /// Every type declaration and extension of `file`, in source order.
    static func all(in file: ModeCRuleFile) -> [ModeCTypeBlock] {
        let collector = Collector(file: file)
        collector.walk(file.tree)
        return collector.blocks
    }

    static func isTypeDeclaration(_ node: some SyntaxProtocol) -> Bool {
        node.is(StructDeclSyntax.self) || node.is(ClassDeclSyntax.self) || node.is(EnumDeclSyntax.self)
            || node.is(ActorDeclSyntax.self) || node.is(ProtocolDeclSyntax.self) || node.is(ExtensionDeclSyntax.self)
    }

    /// The Mode B path a type syntax names (`״א.״ב`), without generic arguments; nil for other types.
    static func path(of type: TypeSyntax, in file: ModeCRuleFile) -> String? {
        if let identifier = type.as(IdentifierTypeSyntax.self) {
            return file.modeB(identifier.name) ?? identifier.name.text
        }
        if let member = type.as(MemberTypeSyntax.self), let base = path(of: member.baseType, in: file) {
            return base + "." + (file.modeB(member.name) ?? member.name.text)
        }
        if let attributed = type.as(AttributedTypeSyntax.self) { return path(of: attributed.baseType, in: file) }
        return nil
    }

    private final class Collector: SyntaxVisitor {
        let file: ModeCRuleFile
        var stack: [String] = []
        var blocks: [ModeCTypeBlock] = []

        init(file: ModeCRuleFile) {
            self.file = file
            super.init(viewMode: .sourceAccurate)
        }

        private func inherited(_ clause: InheritanceClauseSyntax?) -> [Scalars] {
            var result: [Scalars] = []
            func add(_ type: TypeSyntax) {
                if let identifier = type.as(IdentifierTypeSyntax.self) {
                    result.append(file.name(identifier.name))
                } else if let member = type.as(MemberTypeSyntax.self) {
                    result.append(file.name(member.name))
                } else if let attributed = type.as(AttributedTypeSyntax.self) {
                    add(attributed.baseType)
                } else if let composition = type.as(CompositionTypeSyntax.self) {
                    for element in composition.elements { add(element.type) }
                }
            }
            for item in clause?.inheritedTypes ?? [] { add(item.type) }
            return result
        }

        private func enter(
            _ name: String, isExtension: Bool = false, isStruct: Bool = false, _ clause: InheritanceClauseSyntax?,
            _ block: MemberBlockSyntax
        ) -> SyntaxVisitorContinueKind {
            stack.append(name)
            blocks.append(
                ModeCTypeBlock(
                    path: stack.joined(separator: "."), isExtension: isExtension, isStruct: isStruct,
                    inherited: inherited(clause), block: block))
            return .visitChildren
        }

        private func name(_ token: TokenSyntax) -> String { file.modeB(token) ?? token.text }

        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            enter(name(node.name), isStruct: true, node.inheritanceClause, node.memberBlock)
        }
        override func visitPost(_ node: StructDeclSyntax) { stack.removeLast() }

        override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
            enter(name(node.name), node.inheritanceClause, node.memberBlock)
        }
        override func visitPost(_ node: ClassDeclSyntax) { stack.removeLast() }

        override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
            enter(name(node.name), node.inheritanceClause, node.memberBlock)
        }
        override func visitPost(_ node: EnumDeclSyntax) { stack.removeLast() }

        override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
            enter(name(node.name), node.inheritanceClause, node.memberBlock)
        }
        override func visitPost(_ node: ActorDeclSyntax) { stack.removeLast() }

        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            enter(
                ModeCTypeBlock.path(of: node.extendedType, in: file) ?? node.extendedType.trimmedDescription,
                isExtension: true, node.inheritanceClause, node.memberBlock)
        }
        override func visitPost(_ node: ExtensionDeclSyntax) { stack.removeLast() }

        // A protocol's members are requirements, not witnesses: no block, but a path component.
        override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
            stack.append(name(node.name))
            return .visitChildren
        }
        override func visitPost(_ node: ProtocolDeclSyntax) { stack.removeLast() }
    }
}

/// The names Swift binds implicitly, in Yiddish (dictionary 5, `implicit-names:`).
struct ImplicitNames {
    typealias Scalars = [Unicode.Scalar]
    var error: Scalars?
    var newValue: Scalars?
    var oldValue: Scalars?

    init(_ entries: [MacroSelectorDictionary.Entry]) {
        for entry in entries where entry.entry.namespace == MacroSelectorDictionary.implicitNameNamespace {
            let yiddish = Array(entry.entry.yiddish.baseName.unicodeScalars)
            switch entry.entry.english.baseName {
            case "error": error = yiddish
            case "newValue": newValue = yiddish
            case "oldValue": oldValue = yiddish
            default: break
            }
        }
    }

    /// The implicit name of an accessor without a parameter.
    func name(ofAccessor accessor: AccessorDeclSyntax) -> Scalars? {
        guard accessor.parameters == nil else { return nil }
        switch accessor.accessorSpecifier.tokenKind {
        case .keyword(.set), .keyword(.willSet): return newValue
        case .keyword(.didSet): return oldValue
        default: return nil
        }
    }
}

/// Which declaration a bare name refers to, as far as B→C needs it (docs/b-to-c.md §4.9 rule 2).
enum ModeCScope {
    typealias Scalars = [Unicode.Scalar]

    /// Whether the pattern binds `name`.
    static func binds(_ pattern: some SyntaxProtocol, _ name: Scalars, in file: ModeCRuleFile) -> Bool {
        pattern.tokens(viewMode: .sourceAccurate).contains {
            $0.keyPathInParent == \IdentifierPatternSyntax.identifier && file.name($0) == name
        }
    }

    private static func binds(_ element: ConditionElementSyntax, _ name: Scalars, in file: ModeCRuleFile) -> Bool {
        switch element.condition {
        case .optionalBinding(let binding): return binds(binding.pattern, name, in: file)
        case .matchingPattern(let matching): return binds(matching.pattern, name, in: file)
        default: return false
        }
    }

    private static func binds(_ conditions: ConditionElementListSyntax, _ name: Scalars, in file: ModeCRuleFile) -> Bool {
        conditions.contains { binds($0, name, in: file) }
    }

    private static func binds(_ parameters: FunctionParameterListSyntax, _ name: Scalars, in file: ModeCRuleFile) -> Bool {
        parameters.contains { file.name($0.secondName ?? $0.firstName) == name }
    }

    /// Whether a bare reference `name` at `node` refers to something declared between `node` and
    /// `boundary` (or, without one, the member that contains it): a parameter of an enclosing
    /// function, initializer, subscript, closure or accessor; a closure capture; a binding of an
    /// enclosing `if`, `while`, `for`, `case` or `catch`; a `let`, `var`, `guard` binding or local
    /// function in an enclosing block (anywhere in it, except the statement the reference is in);
    /// or the name Swift binds implicitly in an enclosing `catch`, `set`, `willSet` or `didSet`.
    ///
    /// The scopes of a binding in a condition (task 0134): every later condition of its own list
    /// (not an earlier one, not its own initializer); for `if` and `while` the body, not an
    /// `else`; for `guard` the rest of the enclosing block, not the guard's own `else`. The
    /// pattern of a `case` item, of a `catch` item and of a `for` also binds in its own `where`
    /// clause.
    static func isShadowed(
        _ node: some SyntaxProtocol, name: Scalars, in file: ModeCRuleFile, implicit: ImplicitNames,
        boundary: Syntax? = nil
    ) -> Bool {
        var child = Syntax(node)
        while let parent = child.parent {
            if let boundary, child.id == boundary.id { return false }
            if parent.is(MemberBlockSyntax.self) { return false }
            if declares(parent, name, from: child, in: file, implicit: implicit) { return true }
            child = parent
        }
        return false
    }

    private static func declares(
        _ parent: Syntax, _ name: Scalars, from child: Syntax, in file: ModeCRuleFile, implicit: ImplicitNames
    ) -> Bool {
        if let block = parent.as(CodeBlockItemListSyntax.self) {
            for item in block {
                let containsReference = Syntax(item).id == child.id
                switch item.item {
                case .decl(let decl):
                    if let variable = decl.as(VariableDeclSyntax.self) {
                        if !containsReference, variable.bindings.contains(where: { binds($0.pattern, name, in: file) }) {
                            return true
                        }
                    } else if let function = decl.as(FunctionDeclSyntax.self) {
                        if file.name(function.name) == name { return true }
                    }
                case .stmt(let statement):
                    if !containsReference, let guardStatement = statement.as(GuardStmtSyntax.self),
                        binds(guardStatement.conditions, name, in: file)
                    {
                        return true
                    }
                case .expr:
                    break
                }
            }
            return false
        }
        if let closure = parent.as(ClosureExprSyntax.self) {
            guard let signature = closure.signature, Syntax(signature).id != child.id else { return false }
            if let capture = signature.capture, capture.items.contains(where: { file.name($0.name) == name }) {
                return true
            }
            switch signature.parameterClause {
            case .simpleInput(let list)?:
                return list.contains { file.name($0.name) == name }
            case .parameterClause(let clause)?:
                return clause.parameters.contains { file.name($0.secondName ?? $0.firstName) == name }
            case nil:
                return false
            }
        }
        if let function = parent.as(FunctionDeclSyntax.self) {
            return child.keyPathInParent == \FunctionDeclSyntax.body
                && binds(function.signature.parameterClause.parameters, name, in: file)
        }
        if let initializer = parent.as(InitializerDeclSyntax.self) {
            return child.keyPathInParent == \InitializerDeclSyntax.body
                && binds(initializer.signature.parameterClause.parameters, name, in: file)
        }
        if let subscriptDecl = parent.as(SubscriptDeclSyntax.self) {
            return child.keyPathInParent == \SubscriptDeclSyntax.accessorBlock
                && binds(subscriptDecl.parameterClause.parameters, name, in: file)
        }
        if let accessor = parent.as(AccessorDeclSyntax.self) {
            guard child.keyPathInParent == \AccessorDeclSyntax.body else { return false }
            if let parameters = accessor.parameters { return file.name(parameters.name) == name }
            return implicit.name(ofAccessor: accessor) == name
        }
        if let conditions = parent.as(ConditionElementListSyntax.self) {
            // A binding shadows the later conditions of its own list.
            for element in conditions {
                if Syntax(element).id == child.id { return false }
                if binds(element, name, in: file) { return true }
            }
            return false
        }
        if let ifExpression = parent.as(IfExprSyntax.self) {
            return child.keyPathInParent == \IfExprSyntax.body && binds(ifExpression.conditions, name, in: file)
        }
        if let whileStatement = parent.as(WhileStmtSyntax.self) {
            return child.keyPathInParent == \WhileStmtSyntax.body && binds(whileStatement.conditions, name, in: file)
        }
        if let forStatement = parent.as(ForStmtSyntax.self) {
            return (child.keyPathInParent == \ForStmtSyntax.body || child.keyPathInParent == \ForStmtSyntax.whereClause)
                && binds(forStatement.pattern, name, in: file)
        }
        if let switchCase = parent.as(SwitchCaseSyntax.self) {
            guard child.keyPathInParent == \SwitchCaseSyntax.statements, case .case(let label) = switchCase.label else {
                return false
            }
            return label.caseItems.contains { binds($0.pattern, name, in: file) }
        }
        if let caseItem = parent.as(SwitchCaseItemSyntax.self) {
            return child.keyPathInParent == \SwitchCaseItemSyntax.whereClause && binds(caseItem.pattern, name, in: file)
        }
        if let catchItem = parent.as(CatchItemSyntax.self) {
            return child.keyPathInParent == \CatchItemSyntax.whereClause
                && (catchItem.pattern.map { binds($0, name, in: file) } ?? false)
        }
        if let catchClause = parent.as(CatchClauseSyntax.self) {
            guard child.keyPathInParent == \CatchClauseSyntax.body else { return false }
            if catchClause.catchItems.isEmpty { return implicit.error == name }
            return catchClause.catchItems.contains { item in item.pattern.map { binds($0, name, in: file) } ?? false }
        }
        return false
    }

    /// Whether `token` is the name of a bare reference: a `DeclReferenceExpr` that is neither the
    /// member of a member access nor a key-path component.
    static func isBareReference(_ token: TokenSyntax) -> DeclReferenceExprSyntax? {
        guard token.keyPathInParent == \DeclReferenceExprSyntax.baseName,
            let reference = token.parent?.as(DeclReferenceExprSyntax.self),
            reference.keyPathInParent != \MemberAccessExprSyntax.declName,
            reference.keyPathInParent != \KeyPathPropertyComponentSyntax.declName
        else { return nil }
        return reference
    }
}

enum RequirementRules {
    typealias Scalars = [Unicode.Scalar]

    static let fallbackClass = FallbackClass.requirement.rawValue

    static func plan(file: ModeCRuleFile, index: RequirementIndex, facts: TargetFacts, implicit: ImplicitNames) -> ModeCPlan {
        var plan = ModeCPlan()
        let blocks = ModeCTypeBlock.all(in: file)
        // A protocol any file of the target declares is the program's own (task 0134).
        let ownTypes = file.declaredTypes.union(facts.declaredNameSet)

        // (a), (b), (c): witnesses, by whole signature (§4.8).
        for block in blocks where !block.inherited.isEmpty {
            for member in FallbackContextRules.members(of: block.block, modeB: file.modeB) {
                guard
                    let english = index.witnessed(
                        kind: member.kind, signature: member.signature, inherited: block.inherited,
                        declaredTypes: ownTypes)
                else { continue }
                apply(english, to: member, file: file, task: index.task, plan: &plan)
            }
        }

        // (d): the properties the prepass recorded (§4.9).
        var properties: [Scalars: [Scalars: String]] = [:]
        for property in facts.properties {
            properties[Array(property.type.unicodeScalars), default: [:]][Array(property.yiddish.unicodeScalars)] =
                property.english
        }
        if !properties.isEmpty {
            func rewrite(_ token: TokenSyntax, _ names: [Scalars: String]) {
                guard let i = file.index(of: token), let english = names[Array(file.tokens[i].text.unicodeScalars)] else {
                    return
                }
                plan.rewrite(
                    i, to: english, in: file, fallbackClass: fallbackClass,
                    task: index.task(ofProperty: Array(file.tokens[i].text.unicodeScalars), english: english))
            }
            var blockPaths: [SyntaxIdentifier: Scalars] = [:]
            for block in blocks {
                let path = Array(block.path.unicodeScalars)
                blockPaths[block.block.id] = path
                guard let names = properties[path] else { continue }
                // Rule 1: the declarations.
                for token in block.properties { rewrite(token, names) }
                // Rule 2: `self.X` and bare `X` in the members, nested types apart.
                let uses = PropertyUses(file: file, names: names, implicit: implicit)
                for member in block.members where !ModeCTypeBlock.isTypeDeclaration(member) { uses.walk(member) }
                for token in uses.found { rewrite(token, names) }
            }
            // Rule 3: the labels of memberwise initializer calls.
            let memberwise = Set(facts.memberwiseTypes.map { Array($0.unicodeScalars) })
            let calls = MemberwiseCalls(file: file, blockPaths: blockPaths)
            calls.walk(file.tree)
            var extensionInitializers: [Scalars: Set<Scalars>] = [:]
            for initializer in facts.extensionInitializers {
                extensionInitializers[Array(initializer.type.unicodeScalars), default: []].insert(
                    Array(initializer.signature.unicodeScalars))
            }
            for (type, signature, labels) in calls.found where memberwise.contains(type) {
                guard let names = properties[type] else { continue }
                // A call with the signature of an `init` in an extension of the type is that
                // initializer's (task 0135; D-0100 items 1 and 2).
                if extensionInitializers[type]?.contains(signature) == true { continue }
                for label in labels { rewrite(label, names) }
            }
        }

        // (e): associated types in `where` clauses (§4.10).
        let clauses = WhereClauses(file: file, index: index)
        clauses.walk(file.tree)
        for (token, english) in clauses.found {
            if let i = file.index(of: token) {
                plan.rewrite(i, to: english, in: file, fallbackClass: fallbackClass, task: index.task)
            }
        }
        return plan
    }

    /// Writes the base name and every differing label of `member` in English: a label with a
    /// separate internal name is replaced, a label without one gets the English label inserted
    /// before it. Nothing is written when the labels cannot all be written (`_` on one side only).
    private static func apply(
        _ english: Signature, to member: FallbackContextRules.MemberDeclaration, file: ModeCRuleFile, task: String,
        plan: inout ModeCPlan
    ) {
        var replaced: [(Int, String)] = []
        var inserted: [(Int, String)] = []
        if member.kind != .variable {
            guard let labels = english.argumentLabels, labels.count == member.parameters.count else { return }
            for (parameter, label) in zip(member.parameters, labels) {
                let yiddish = parameter.first.flatMap(file.modeB) ?? "_"
                if HebrewText.sameScalars(yiddish, label) { continue }
                guard let token = parameter.first, let i = file.index(of: token), label != "_" else { return }
                if parameter.hasSecondName { replaced.append((i, label)) } else { inserted.append((i, label)) }
            }
        }
        if let name = member.name, let i = file.index(of: name) {
            plan.rewrite(i, to: english.baseName, in: file, fallbackClass: fallbackClass, task: task)
        }
        for (i, label) in replaced { plan.rewrite(i, to: label, in: file, fallbackClass: fallbackClass, task: task) }
        for (i, label) in inserted where plan.before[i] == nil {
            plan.before[i] = [
                ModeCPlan.Insertion(text: label, kind: .fallback, trailing: " ", fallbackClass: fallbackClass, task: task)
            ]
        }
    }

    /// §4.9 rule 2: the name tokens of `self.X` and of bare, unshadowed `X` for the names given.
    private final class PropertyUses: SyntaxVisitor {
        let file: ModeCRuleFile
        let names: [Scalars: String]
        let implicit: ImplicitNames
        var found: [TokenSyntax] = []

        init(file: ModeCRuleFile, names: [Scalars: String], implicit: ImplicitNames) {
            self.file = file
            self.names = names
            self.implicit = implicit
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
        override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
        override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
        override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
        override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind { .skipChildren }

        override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
            guard node.argumentNames == nil, let name = file.scalars(node.baseName), names[name] != nil else {
                return .visitChildren
            }
            if node.keyPathInParent == \MemberAccessExprSyntax.declName {
                if let access = node.parent?.as(MemberAccessExprSyntax.self),
                    let base = access.base?.as(DeclReferenceExprSyntax.self), base.baseName.tokenKind == .keyword(.self)
                {
                    found.append(node.baseName)
                }
            } else if ModeCScope.isBareReference(node.baseName) != nil,
                !ModeCScope.isShadowed(node, name: name, in: file, implicit: implicit)
            {
                found.append(node.baseName)
            }
            return .visitChildren
        }
    }

    /// §4.9 rule 3: calls whose callee names a type (`T(…)`, `T<…>(…)`, `T.init(…)`, `Self(…)`
    /// inside a type, `self.init(…)` in an initializer) and the compound names `T.init(a:b:)`, with
    /// their label tokens.
    private final class MemberwiseCalls: SyntaxVisitor {
        let file: ModeCRuleFile
        let blockPaths: [SyntaxIdentifier: Scalars]
        /// `signature`: the argument labels in Mode B as an initializer's signature, `(l1:_:)`.
        var found: [(type: Scalars, signature: Scalars, labels: [TokenSyntax])] = []

        init(file: ModeCRuleFile, blockPaths: [SyntaxIdentifier: Scalars]) {
            self.file = file
            self.blockPaths = blockPaths
            super.init(viewMode: .sourceAccurate)
        }

        private func enclosingType(_ node: some SyntaxProtocol) -> String? {
            var current = Syntax(node)
            while let parent = current.parent {
                if let path = blockPaths[parent.id] { return String(String.UnicodeScalarView(path)) }
                current = parent
            }
            return nil
        }

        private func typePath(_ expression: ExprSyntax) -> String? {
            if let reference = expression.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil {
                if reference.baseName.tokenKind == .keyword(.Self) { return enclosingType(reference) }
                return file.modeB(reference.baseName)
            }
            if let specialization = expression.as(GenericSpecializationExprSyntax.self) {
                return typePath(specialization.expression)
            }
            if let access = expression.as(MemberAccessExprSyntax.self), let base = access.base {
                let isInit = access.declName.baseName.tokenKind == .keyword(.`init`)
                // `self.init(…)` in an initializer of an extension of T is T's initializer.
                if isInit, base.as(DeclReferenceExprSyntax.self)?.baseName.tokenKind == .keyword(.`self`) {
                    return enclosingType(access)
                }
                // The labels of a compound name belong to `init` alone: `T.init(a:b:)`.
                guard access.declName.argumentNames == nil || isInit, let path = typePath(base) else { return nil }
                if isInit { return path }
                return file.modeB(access.declName.baseName).map { path + "." + $0 }
            }
            return nil
        }

        /// A compound name of an initializer, `T.init(a:b:)`: its labels are those of the call
        /// `T.init(a: …, b: …)` (task 0204).
        override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
            if node.declName.baseName.tokenKind == .keyword(.`init`), let names = node.declName.argumentNames,
                let path = typePath(ExprSyntax(node))
            {
                var signature: Scalars = ["("]
                var labels: [TokenSyntax] = []
                for argument in names.arguments {
                    if argument.name.tokenKind == .wildcard {
                        signature += ["_", ":"]
                    } else {
                        signature += file.name(argument.name) + [":"]
                        labels.append(argument.name)
                    }
                }
                if !labels.isEmpty { found.append((Array(path.unicodeScalars), signature + [")"], labels)) }
            }
            return .visitChildren
        }

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            let labels = node.arguments.compactMap(\.label)
            if !labels.isEmpty, let path = typePath(node.calledExpression) {
                var signature: Scalars = ["("]
                for argument in node.arguments {
                    signature += (argument.label.map(file.name) ?? ["_"]) + [":"]
                }
                found.append((Array(path.unicodeScalars), signature + [")"], labels))
            }
            return .visitChildren
        }
    }

    /// §4.10: the member-type components of generic `where` clauses that name an associated type.
    private final class WhereClauses: SyntaxVisitor {
        let file: ModeCRuleFile
        let index: RequirementIndex
        var found: [(TokenSyntax, String)] = []
        private var genericParameters: Set<Scalars> = []

        init(file: ModeCRuleFile, index: RequirementIndex) {
            self.file = file
            self.index = index
            super.init(viewMode: .sourceAccurate)
        }

        /// The English name for a component that is an associated type of dictionary 2 and not a
        /// name of the file's own.
        private func associatedType(_ token: TokenSyntax) -> String? {
            guard let name = file.scalars(token), !file.declared.contains(name) else { return nil }
            return index.associatedType(name)
        }

        /// A base under which a component names an associated type: `Self`, a generic parameter in
        /// scope, or (recursively) an associated type.
        private func isAssociatedTypeBase(_ type: TypeSyntax) -> Bool {
            if let identifier = type.as(IdentifierTypeSyntax.self) {
                if identifier.name.tokenKind == .keyword(.Self) { return true }
                if genericParameters.contains(file.name(identifier.name)) { return true }
                return associatedType(identifier.name) != nil
            }
            if let member = type.as(MemberTypeSyntax.self) {
                return associatedType(member.name) != nil && isAssociatedTypeBase(member.baseType)
            }
            return false
        }

        override func visit(_ node: GenericWhereClauseSyntax) -> SyntaxVisitorContinueKind {
            genericParameters = []
            var current = Syntax(node)
            while let parent = current.parent {
                for child in parent.children(viewMode: .sourceAccurate) {
                    guard let clause = child.as(GenericParameterClauseSyntax.self) else { continue }
                    for parameter in clause.parameters { genericParameters.insert(file.name(parameter.name)) }
                }
                current = parent
            }
            for token in node.tokens(viewMode: .sourceAccurate) where token.keyPathInParent == \MemberTypeSyntax.name {
                guard let member = token.parent?.as(MemberTypeSyntax.self), let english = associatedType(token),
                    isAssociatedTypeBase(member.baseType)
                else { continue }
                found.append((token, english))
            }
            return .visitChildren
        }
    }
}
