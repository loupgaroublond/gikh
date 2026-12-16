// Internal: reading one interface text with swift-syntax (BG §6), keeping everything the emitter
// needs (BG §7.2, §7.3) as text. swift-syntax types never leave this file.

import SwiftParser
import SwiftParserDiagnostics
import SwiftSyntax

/// One parameter of a function, initializer, subscript or enum-case payload, as text.
struct ReadParameter {
    /// Attributes written before the first name (`@_inheritActorContext`), verbatim, or nil.
    var attributes: String?
    /// The English argument label (`_` for none).
    var label: String
    /// The internal name used in the wrapper and its call.
    var internalName: String
    /// The type, copied.
    var type: String
    /// The default value expression, copied, or nil.
    var defaultValue: String?
    var isInout: Bool
    var isAutoclosure: Bool
    var isPack: Bool
}

/// One declaration with everything the emitter needs (BG §7.2, §7.3).
struct ReadDeclaration {
    var declaration: InterfaceDeclaration
    /// D-0061 item 2: the original is `@_disfavoredOverload`.
    var originalIsDisfavored = false
    /// D-0061 item 2: an English call could reach the wrapper (an initializer or subscript, so the
    /// same base name, callable without writing a Yiddish label).
    var reachableWithoutALabel = false
    /// Skipped by D-0061 alone (a disfavored original an English call could reach): the
    /// `disfavored-original` gap of D-0084 item 3.
    var disfavoredSkip = false
    /// D-0084 item 5: disfavored because the overload an English call of a shared call shape takes
    /// is disfavored by D-0061 item 2(b). Set by `BibliotekFamilies`, not by the reader.
    var familyDisfavored = false
    /// Index of the interface it was read from (its file is that interface's group's file).
    var interfaceIndex = 0
    /// `M`: the declaring module of the outermost type, or the interface's module at top level.
    var declaringModule: String
    /// `T`: the type path in `M` (empty at top level).
    var typePath: [String]
    /// The `where` clause of the enclosing extension, copied (`where …`), or nil.
    var extensionWhere: String?
    /// Copied attributes, in emission order.
    var attributes: [String] = []
    /// Copied modifiers (`static`, `mutating`, …), in source order.
    var modifiers: [String] = []
    var genericClause: String?
    var whereClause: String?
    var parameters: [ReadParameter] = []
    var effects: String?
    var isAsync = false
    var isThrowing = false
    var result: String?
    var isStatic = false
    // Properties.
    var propertyType: String?
    var settable = false
    var nonmutatingSet = false
    /// Task 0158: the declared type was corrected (D-0074 item 5): the wrapper module's compiler sees
    /// another type for the original than the wrapper declares, so its storage cannot be yielded.
    var typeCorrected = false
    var getterEffects: String?
    var getterModifier: String?
    var getterIsAsync = false
    var getterThrows = false
    // Initializers.
    var failable: String?
    // Types.
    var genericArguments: String?
    var isProtocol = false
    /// A protocol: the protocols it inherits from that belong to a configured group, as type
    /// namespaces (`Kit.Command`), in interface order (BG §9.2a; W09 Q9).
    var parents: [Namespace] = []
    var isAssociatedType = false
    /// The kind of the type `T` (`class`, `struct`, `enum`, `protocol`, `actor`) when known here.
    var parentKind: String?
    /// The parent type is a `@propertyWrapper`.
    var parentIsPropertyWrapper = false
    /// Identity of the declaration's shape for removing duplicates across interfaces.
    var shapeKey = ""
    /// D-0122 item 1: a function emitted into the client (`@_alwaysEmitIntoClient` or
    /// `@export(implementation)`) with an opaque result whose body in the interface holds an
    /// availability condition. A module that uses it must name it in its own source (task 0146).
    var needsAnchor = false
}

/// One type declared in an interface (for nested type aliases, initializers of classes and
/// property-wrapper labels).
struct ReadType {
    var module: String
    var path: [String]
    var kind: String
    /// Generic parameter names, packs written `each T`.
    var genericParameters: [String]
    var isPropertyWrapper: Bool
}

/// Task 0227: one public top-level `macro` declaration of an interface, as text (BG §6.2a). Read
/// for every macro; the generator declares a Yiddish macro only for the five of
/// ``BibliotekMacros/implementations``.
struct ReadMacro {
    var module: String
    /// The group of `module` (a macro is always top level).
    var namespace: Namespace
    var name: String
    /// Every attribute, copied in source order: `@available`, `@attached(…)`, `@freestanding(…)`.
    var attributes: [String]
    var genericClause: String?
    var parameters: [ReadParameter]
    var result: String?
    /// The macro's definition after `=`, copied: `#externalMacro(module: "M", type: "T")`.
    var definition: String
    /// `module:` and `type:` of `#externalMacro`, or nil for any other definition.
    var externalModule: String?
    var externalType: String?
    var whereClause: String?
    /// `.deprecated` or `.unavailable` from its own `@available`, or nil.
    var skip: UnwrappedReason?
    var line: Int
    /// Index of the interface it was read from (set by the generator).
    var interfaceIndex = 0
}

struct ReadInterface {
    var declarations: [ReadDeclaration]
    var types: [ReadType]
    /// Task 0227: the interface's public macros, in source order.
    var macros: [ReadMacro] = []
    /// `import` lines: the full dotted path and whether `@preconcurrency` is written.
    var imports: [(path: String, preconcurrency: Bool)]
    /// `-public-module-name P` of the interface's module flags: the module may only be imported
    /// as `P` (SwiftUICore is public as SwiftUI).
    var publicModuleName: String?
    /// The language mode the interface states (`-language-mode N` or `-swift-version N` in its
    /// module flags), nil when it states none (a Clang synthesis). D-0061 item 1.
    var languageMode: Int?
}

enum InterfaceReading {

    static func read(_ interface: InterfaceText, config: BibliotekConfig) throws(BibliotekError) -> ReadInterface {
        guard config.group(ofModule: interface.module) != nil else {
            throw .interfaceOutsideGroups(module: interface.module)
        }
        let tree = Parser.parse(source: interface.source.text)
        let reader = Reader(interface: interface, config: config, tree: tree)
        try reader.checkDiagnostics()
        reader.run()
        var publicModuleName: String?
        var languageMode: Int?
        for line in interface.source.text.split(separator: "\n", maxSplits: 8).prefix(8) where line.hasPrefix("// swift-module-flags") {
            let words = line.split(separator: " ")
            if let i = words.firstIndex(of: "-public-module-name"), i + 1 < words.count { publicModuleName = String(words[i + 1]) }
            for flag in ["-language-mode", "-swift-version"] {
                if let i = words.firstIndex(of: Substring(flag)), i + 1 < words.count,
                    let mode = Int(words[i + 1].split(separator: ".").first ?? "")
                {
                    languageMode = mode
                }
            }
        }
        return ReadInterface(
            declarations: reader.declarations, types: reader.types, macros: reader.macros, imports: reader.imports,
            publicModuleName: publicModuleName, languageMode: languageMode)
    }

    /// Copies a syntax fragment: its tokens' texts in order; between two tokens nothing if the
    /// source has no trivia between them, otherwise exactly one space (BG §17).
    static func fragment(_ node: some SyntaxProtocol) -> String {
        var result = ""
        var previous: TokenSyntax?
        for token in node.tokens(viewMode: .sourceAccurate) {
            if token.presence == .missing { continue }
            if let previous, !previous.trailingTrivia.isEmpty || !token.leadingTrivia.isEmpty {
                result += " "
            }
            result += token.text
            previous = token
        }
        return result
    }

    /// The identifier without backticks.
    static func plain(_ token: TokenSyntax) -> String {
        if let identifier = token.identifier { return identifier.name }
        var text = token.text
        if text.hasPrefix("`"), text.hasSuffix("`"), text.count >= 2 { text = String(text.dropFirst().dropLast()) }
        return text
    }
}

// MARK: - The reader

final class Reader {
    let interface: InterfaceText
    let config: BibliotekConfig
    let tree: SourceFileSyntax
    let module: String
    let converter: SourceLocationConverter
    let configModules: Set<String>
    var deploymentTarget: [Int]

    var declarations: [ReadDeclaration] = []
    var types: [ReadType] = []
    var macros: [ReadMacro] = []
    var imports: [(path: String, preconcurrency: Bool)] = []

    /// Member declarations a parse diagnostic falls in: read as `unsupported-feature`.
    var unsupportedDecls: Set<SyntaxIdentifier> = []
    /// Names of hidden (non-public or underscored) protocols of this interface, and their
    /// conformers (type paths in order of appearance).
    var hiddenProtocols: Set<String> = []
    var conformers: [String: [[String]]] = [:]
    /// Hidden (underscored) top-level types of this interface that a public, non-generic top-level
    /// `typealias A = M._T` of the same interface names: `_T` → the alias names in order of
    /// appearance (BG §6.1a, D-0111 item 1).
    var hiddenTypeAliases: [String: [String]] = [:]
    /// Paths of the types this interface declares `@propertyWrapper`, hidden ones included.
    var propertyWrapperTypes: Set<String> = []
    /// Types declared in this interface: path → kind.
    var declaredTypes: [String: String] = [:]
    /// Module names used when normalizing types for the shape key.
    var moduleNames: Set<String>

    init(interface: InterfaceText, config: BibliotekConfig, tree: SourceFileSyntax) {
        self.interface = interface
        self.config = config
        self.tree = tree
        self.module = interface.module
        self.converter = SourceLocationConverter(fileName: interface.source.file, tree: tree)
        self.configModules = Set(config.groups.flatMap(\.modules))
        self.deploymentTarget = Reader.version(config.deploymentTarget)
        self.moduleNames = configModules
    }

    func line(_ node: some SyntaxProtocol) -> Int {
        converter.location(for: node.positionAfterSkippingLeadingTrivia).line
    }

    // MARK: Diagnostics

    /// A diagnostic inside a member declaration makes that declaration `unsupported-feature`
    /// (BG §6.3); any other diagnostic fails the interface.
    func checkDiagnostics() throws(BibliotekError) {
        let diagnostics = ParseDiagnosticsGenerator.diagnostics(for: tree)
            .sorted { $0.position.utf8Offset < $1.position.utf8Offset }
        for diagnostic in diagnostics {
            var member: Syntax?
            if let token = tree.token(at: diagnostic.position) ?? tree.lastToken(viewMode: .sourceAccurate) {
                var node: Syntax? = Syntax(token)
                while let current = node {
                    if current.is(DeclSyntax.self), current.parent?.is(MemberBlockItemSyntax.self) == true {
                        member = current
                        break
                    }
                    node = current.parent
                }
            }
            if let member {
                unsupportedDecls.insert(member.id)
            } else {
                let line = converter.location(for: diagnostic.position).line
                throw .interfaceDoesNotParse(file: interface.source.file, line: line)
            }
        }
    }

    // MARK: #if

    func activeTopLevel(_ list: CodeBlockItemListSyntax) -> [DeclSyntax] {
        var result: [DeclSyntax] = []
        for item in list {
            guard case .decl(let decl) = item.item else { continue }
            if let ifConfig = decl.as(IfConfigDeclSyntax.self) {
                guard let clause = Reader.activeClause(ifConfig), let elements = clause.elements else { continue }
                switch elements {
                case .statements(let statements): result += activeTopLevel(statements)
                case .decls(let decls): result += activeMembers(decls)
                default: break
                }
            } else {
                result.append(decl)
            }
        }
        return result
    }

    func activeMembers(_ list: MemberBlockItemListSyntax) -> [DeclSyntax] {
        var result: [DeclSyntax] = []
        for item in list {
            if let ifConfig = item.decl.as(IfConfigDeclSyntax.self) {
                guard let clause = Reader.activeClause(ifConfig), let elements = clause.elements else { continue }
                switch elements {
                case .decls(let decls): result += activeMembers(decls)
                case .statements(let statements): result += activeTopLevel(statements)
                default: break
                }
            } else {
                result.append(item.decl)
            }
        }
        return result
    }

    /// The clause the current compiler (Swift 6.4 for macOS on arm64, not Embedded) takes.
    static func activeClause(_ ifConfig: IfConfigDeclSyntax) -> IfConfigClauseSyntax? {
        for clause in ifConfig.clauses {
            guard let condition = clause.condition else { return clause }  // #else
            if evaluate(condition) { return clause }
        }
        return nil
    }

    static func evaluate(_ expr: ExprSyntax) -> Bool {
        if let tuple = expr.as(TupleExprSyntax.self), tuple.elements.count == 1, let first = tuple.elements.first {
            return evaluate(first.expression)
        }
        if let prefix = expr.as(PrefixOperatorExprSyntax.self), prefix.operator.text == "!" {
            return !evaluate(prefix.expression)
        }
        if let bool = expr.as(BooleanLiteralExprSyntax.self) { return bool.literal.text == "true" }
        if let infix = expr.as(InfixOperatorExprSyntax.self), let op = infix.operator.as(BinaryOperatorExprSyntax.self) {
            switch op.operator.text {
            case "&&": return evaluate(infix.leftOperand) && evaluate(infix.rightOperand)
            case "||": return evaluate(infix.leftOperand) || evaluate(infix.rightOperand)
            default: return false
            }
        }
        if let sequence = expr.as(SequenceExprSyntax.self) {
            // Unfolded `a && b || c`: `&&` binds tighter than `||`.
            var orGroups: [[ExprSyntax]] = [[]]
            for element in sequence.elements {
                if let op = element.as(BinaryOperatorExprSyntax.self) {
                    if op.operator.text == "||" { orGroups.append([]) }
                    continue
                }
                orGroups[orGroups.count - 1].append(element)
            }
            return orGroups.contains { group in group.allSatisfy { evaluate($0) } }
        }
        if let reference = expr.as(DeclReferenceExprSyntax.self) {
            let name = reference.baseName.text
            if name == "$Embedded" { return false }
            return name.hasPrefix("$")
        }
        if let call = expr.as(FunctionCallExprSyntax.self) {
            let name = InterfaceReading.fragment(call.calledExpression)
            let argument = call.arguments.first.map { InterfaceReading.fragment($0.expression) } ?? ""
            switch name {
            case "compiler", "swift", "_compiler_version":
                if argument.hasPrefix(">=") { return version(String(argument.dropFirst(2))).lexicographicallyPrecedes([6, 4, 3]) }
                if argument.hasPrefix("<") { return !version(String(argument.dropFirst(1))).lexicographicallyPrecedes([6, 4, 3]) }
                return false
            case "hasFeature", "hasAttribute", "canImport", "_hasAtomicBitWidth":
                return true
            case "os":
                return ["macOS", "OSX", "anyAppleOS", "Darwin"].contains(argument)
            case "arch":
                return argument == "arm64"
            case "_pointerBitWidth":
                return argument == "_64"
            case "_endian":
                return argument == "little"
            case "_runtime":
                return argument == "_ObjC"
            default:
                return false
            }
        }
        return false
    }

    static func version(_ text: String) -> [Int] {
        text.trimmingCharacters().split(separator: ".").map { Int($0) ?? 0 }
    }

    // MARK: The walk

    func run() {
        let top = activeTopLevel(tree.statements)
        prepass(top)
        for decl in top {
            if let importDecl = decl.as(ImportDeclSyntax.self) {
                let path = importDecl.path.map { $0.name.text }.joined(separator: ".")
                let preconcurrency = importDecl.attributes.contains {
                    $0.as(AttributeSyntax.self).map { InterfaceReading.fragment($0.attributeName) == "preconcurrency" }
                        ?? false
                }
                imports.append((path, preconcurrency))
            } else if let ext = decl.as(ExtensionDeclSyntax.self) {
                readExtension(ext)
            } else if let info = TypeInfo(decl) {
                readType(decl, info, context: Context(
                    namespace: groupName(of: module).map { [$0] } ?? [], module: module, path: [], availability: [],
                    extensionWhere: nil, isProtocolBody: false, parentKind: nil, parentIsPropertyWrapper: false,
                    parentIsOpenClass: false))
            } else if let macro = decl.as(MacroDeclSyntax.self) {
                readMacro(macro)
            } else if decl.is(FunctionDeclSyntax.self) || decl.is(VariableDeclSyntax.self) {
                guard let group = groupName(of: module) else { continue }
                readMember(decl, context: Context(
                    namespace: [group], module: module, path: [], availability: [], extensionWhere: nil,
                    isProtocolBody: false, parentKind: nil, parentIsPropertyWrapper: false, parentIsOpenClass: false))
            }
        }
    }

    func groupName(of module: String) -> String? { config.group(ofModule: module)?.english }

    /// Task 0227 (BG §6.2a): a public, not underscored, not SPI top-level macro.
    func readMacro(_ macro: MacroDeclSyntax) {
        let name = InterfaceReading.plain(macro.name)
        guard Reader.isPublic(macro.modifiers), !name.hasPrefix("_"), !Reader.hasSPI(macro.attributes),
            let group = groupName(of: module), let definition = macro.definition
        else { return }
        var externalModule: String?
        var externalType: String?
        if let expansion = definition.value.as(MacroExpansionExprSyntax.self), expansion.macroName.text == "externalMacro" {
            for argument in expansion.arguments {
                guard let literal = argument.expression.as(StringLiteralExprSyntax.self) else { continue }
                let value = literal.segments.compactMap { $0.as(StringSegmentSyntax.self)?.content.text }.joined()
                switch argument.label?.text {
                case "module": externalModule = value
                case "type": externalType = value
                default: break
                }
            }
        }
        macros.append(ReadMacro(
            module: module, namespace: Namespace(group), name: name,
            attributes: macro.attributes.compactMap { $0.as(AttributeSyntax.self) }.map { InterfaceReading.fragment($0) },
            genericClause: macro.genericParameterClause.map { InterfaceReading.fragment($0) },
            parameters: parameters(macro.signature.parameterClause, isSubscript: false),
            result: macro.signature.returnClause.map { InterfaceReading.fragment($0.type) },
            definition: InterfaceReading.fragment(definition.value), externalModule: externalModule,
            externalType: externalType, whereClause: macro.genericWhereClause.map { InterfaceReading.fragment($0) },
            skip: skip(availability: Reader.availabilityAttributes(macro.attributes)), line: line(macro)))
    }

    /// Records declared types, hidden protocols and their conformers.
    func prepass(_ top: [DeclSyntax]) {
        func visitType(_ decl: DeclSyntax, path: [String]) {
            guard let info = TypeInfo(decl) else { return }
            let full = path + [info.name]
            declaredTypes[full.joined(separator: ".")] = info.kind
            if Reader.isPropertyWrapper(info.attributes) { propertyWrapperTypes.insert(full.joined(separator: ".")) }
            if info.kind == "protocol", path.isEmpty, !(Reader.isPublic(info.modifiers) && !info.name.hasPrefix("_")) {
                hiddenProtocols.insert(info.name)
            }
            if let members = info.members {
                for member in activeMembers(members) { visitType(member, path: full) }
            }
        }
        for decl in top { visitType(decl, path: []) }
        // Public aliases of hidden types, in order of appearance (BG §6.1a).
        for decl in top {
            guard let alias = decl.as(TypeAliasDeclSyntax.self), Reader.isPublic(alias.modifiers),
                !Reader.hasSPI(alias.attributes), alias.genericParameterClause == nil,
                let (m, path) = resolve(alias.initializer.value), m == module, path.count == 1,
                isHiddenType(path[0])
            else { continue }
            let name = InterfaceReading.plain(alias.name)
            guard !name.hasPrefix("_") else { continue }
            var list = hiddenTypeAliases[path[0], default: []]
            if !list.contains(name) { list.append(name) }
            hiddenTypeAliases[path[0]] = list
        }
        // Conformances, in order of appearance.
        func addConformances(_ clause: InheritanceClauseSyntax?, conformer: [String]) {
            guard let clause else { return }
            for inherited in clause.inheritedTypes {
                guard let (m, path) = resolve(inherited.type), m == module, path.count == 1,
                    hiddenProtocols.contains(path[0]) || path[0].hasPrefix("_")
                else { continue }
                var list = conformers[path[0], default: []]
                if !list.contains(conformer) { list.append(conformer) }
                conformers[path[0]] = list
            }
        }
        func visitConformances(_ decl: DeclSyntax, path: [String], counted: Bool) {
            if let ext = decl.as(ExtensionDeclSyntax.self) {
                guard let (m, extPath) = resolve(ext.extendedType), m == module,
                    let kind = declaredTypes[extPath.joined(separator: ".")], kind != "protocol",
                    !extPath.contains(where: { $0.hasPrefix("_") })
                else { return }
                addConformances(ext.inheritanceClause, conformer: extPath)
                return
            }
            guard let info = TypeInfo(decl) else { return }
            let full = path + [info.name]
            let isCounted = counted && Reader.isPublic(info.modifiers) && !info.name.hasPrefix("_")
            if isCounted, info.kind != "protocol" { addConformances(info.inheritance, conformer: full) }
            if let members = info.members {
                for member in activeMembers(members) { visitConformances(member, path: full, counted: isCounted) }
            }
        }
        for decl in top { visitConformances(decl, path: [], counted: true) }
    }

    /// `name` is an underscored top-level struct, class, enum or actor this interface declares.
    func isHiddenType(_ name: String) -> Bool {
        guard name.hasPrefix("_"), let kind = declaredTypes[name] else { return false }
        return kind != "protocol" && kind != "typealias"
    }

    /// The module and type path an extended or inherited type names (BG §6.2), or nil.
    func resolve(_ type: TypeSyntax) -> (String, [String])? {
        var components: [String] = []
        var selector: String?
        var current: TypeSyntax? = type
        while let node = current {
            if let identifier = node.as(IdentifierTypeSyntax.self) {
                components.insert(InterfaceReading.plain(identifier.name), at: 0)
                if let moduleSelector = identifier.moduleSelector { selector = moduleSelector.moduleName.text }
                current = nil
            } else if let member = node.as(MemberTypeSyntax.self) {
                components.insert(InterfaceReading.plain(member.name), at: 0)
                current = member.baseType
            } else if let attributed = node.as(AttributedTypeSyntax.self) {
                current = attributed.baseType
            } else {
                return nil
            }
        }
        guard !components.isEmpty else { return nil }
        if let selector { return (selector, components) }
        if components.count >= 2, configModules.contains(components[0]) {
            return (components[0], Array(components.dropFirst()))
        }
        if declaredTypes[components.joined(separator: ".")] != nil { return (module, components) }
        return nil
    }

    struct Context {
        /// Namespace components: the group, then the type path.
        var namespace: [String]
        /// `M`: the module of the outermost type.
        var module: String
        var path: [String]
        /// `@available` attributes of the enclosing types (outermost first) and extension.
        var availability: [AttributeSyntax]
        var extensionWhere: String?
        var isProtocolBody: Bool
        var parentKind: String?
        var parentIsPropertyWrapper: Bool
        var parentIsOpenClass: Bool
    }

    /// The pieces of a type declaration.
    struct TypeInfo {
        var name: String
        var kind: String
        var attributes: AttributeListSyntax
        var modifiers: DeclModifierListSyntax
        var genericClause: GenericParameterClauseSyntax?
        var whereClause: GenericWhereClauseSyntax?
        var inheritance: InheritanceClauseSyntax?
        var members: MemberBlockItemListSyntax?
        var node: DeclSyntax

        init?(_ decl: DeclSyntax) {
            node = decl
            if let d = decl.as(StructDeclSyntax.self) {
                (name, kind, attributes, modifiers) = (InterfaceReading.plain(d.name), "struct", d.attributes, d.modifiers)
                (genericClause, whereClause, inheritance, members) = (d.genericParameterClause, d.genericWhereClause, d.inheritanceClause, d.memberBlock.members)
            } else if let d = decl.as(ClassDeclSyntax.self) {
                (name, kind, attributes, modifiers) = (InterfaceReading.plain(d.name), "class", d.attributes, d.modifiers)
                (genericClause, whereClause, inheritance, members) = (d.genericParameterClause, d.genericWhereClause, d.inheritanceClause, d.memberBlock.members)
            } else if let d = decl.as(EnumDeclSyntax.self) {
                (name, kind, attributes, modifiers) = (InterfaceReading.plain(d.name), "enum", d.attributes, d.modifiers)
                (genericClause, whereClause, inheritance, members) = (d.genericParameterClause, d.genericWhereClause, d.inheritanceClause, d.memberBlock.members)
            } else if let d = decl.as(ActorDeclSyntax.self) {
                (name, kind, attributes, modifiers) = (InterfaceReading.plain(d.name), "actor", d.attributes, d.modifiers)
                (genericClause, whereClause, inheritance, members) = (d.genericParameterClause, d.genericWhereClause, d.inheritanceClause, d.memberBlock.members)
            } else if let d = decl.as(ProtocolDeclSyntax.self) {
                (name, kind, attributes, modifiers) = (InterfaceReading.plain(d.name), "protocol", d.attributes, d.modifiers)
                (genericClause, whereClause, inheritance, members) = (nil, d.genericWhereClause, d.inheritanceClause, d.memberBlock.members)
            } else if let d = decl.as(TypeAliasDeclSyntax.self) {
                (name, kind, attributes, modifiers) = (InterfaceReading.plain(d.name), "typealias", d.attributes, d.modifiers)
                (genericClause, whereClause, inheritance, members) = (d.genericParameterClause, d.genericWhereClause, nil, nil)
            } else {
                return nil
            }
        }
    }

    static func isPublic(_ modifiers: DeclModifierListSyntax) -> Bool {
        modifiers.contains { ($0.name.text == "public" || $0.name.text == "open") && $0.detail == nil }
    }

    static func attributeName(_ attribute: AttributeSyntax) -> String {
        InterfaceReading.fragment(attribute.attributeName)
    }

    static func hasSPI(_ attributes: AttributeListSyntax) -> Bool {
        attributes.contains { $0.as(AttributeSyntax.self).map { attributeName($0) == "_spi" } ?? false }
    }

    /// D-0122 item 1. The three conditions are read from the syntax: the attribute, a `some` in the
    /// result type, and `#available` or `#unavailable` anywhere in the body the interface prints.
    static func needsAnchor(_ function: FunctionDeclSyntax) -> Bool {
        let clientEmitted = function.attributes.contains { element in
            guard let attribute = element.as(AttributeSyntax.self) else { return false }
            switch attributeName(attribute) {
            case "_alwaysEmitIntoClient": return true
            case "export":
                return attribute.arguments.map { $0.tokens(viewMode: .sourceAccurate).map(\.text) == ["implementation"] } ?? false
            default: return false
            }
        }
        guard clientEmitted, let result = function.signature.returnClause?.type, let body = function.body else { return false }
        guard result.tokens(viewMode: .sourceAccurate).contains(where: { $0.tokenKind == .keyword(.some) }) else { return false }
        return body.tokens(viewMode: .sourceAccurate).contains {
            $0.tokenKind == .poundAvailable || $0.tokenKind == .poundUnavailable
        }
    }

    static func isPropertyWrapper(_ attributes: AttributeListSyntax) -> Bool {
        attributes.contains { $0.as(AttributeSyntax.self).map { attributeName($0) == "propertyWrapper" } ?? false }
    }

    static func availabilityAttributes(_ attributes: AttributeListSyntax) -> [AttributeSyntax] {
        attributes.compactMap { $0.as(AttributeSyntax.self) }.filter { attributeName($0) == "available" }
    }

    // MARK: Types

    func readType(_ decl: DeclSyntax, _ info: TypeInfo, context: Context) {
        guard Reader.isPublic(info.modifiers) || context.isProtocolBody, !info.name.hasPrefix("_"),
            !Reader.hasSPI(info.attributes), let group = groupName(of: context.module)
        else { return }
        let path = context.path + [info.name]
        let isPropertyWrapper = Reader.isPropertyWrapper(info.attributes)
        let genericParameters = info.genericClause?.parameters.map { parameter in
            (parameter.specifier.map { $0.text + " " } ?? "") + InterfaceReading.plain(parameter.name)
        } ?? []
        types.append(ReadType(
            module: context.module, path: path, kind: info.kind, genericParameters: genericParameters,
            isPropertyWrapper: isPropertyWrapper))

        let availability = context.availability + Reader.availabilityAttributes(info.attributes)
        var read = ReadDeclaration(
            declaration: InterfaceDeclaration(
                kind: .type, module: module, namespace: Namespace(context.namespace.joined(separator: ".")),
                english: Signature(baseName: info.name, argumentLabels: nil), contexts: [],
                skip: skip(availability: availability), line: line(decl)),
            declaringModule: context.module, typePath: context.path, extensionWhere: nil)
        read.attributes = availability.map { InterfaceReading.fragment($0) }
        read.isProtocol = info.kind == "protocol"
        if info.kind == "protocol" {
            for inherited in info.inheritance?.inheritedTypes ?? [] {
                guard let (parentModule, parentPath) = resolve(inherited.type), let parentGroup = groupName(of: parentModule)
                else { continue }
                let parent = Namespace(([parentGroup] + parentPath).joined(separator: "."))
                if !read.parents.contains(parent) { read.parents.append(parent) }
            }
        }
        read.parentKind = context.parentKind
        if info.kind != "protocol" {
            read.genericClause = info.genericClause.map { InterfaceReading.fragment($0) }
            read.whereClause = info.whereClause.map { InterfaceReading.fragment($0) }
            if !genericParameters.isEmpty {
                read.genericArguments = "<" + genericParameters.map {
                    $0.hasPrefix("each ") ? "repeat " + $0 : $0
                }.joined(separator: ", ") + ">"
            }
        }
        read.shapeKey = "type|" + read.declaration.namespace.path + "|" + info.name
        append(read)

        guard let members = info.members else { return }
        let inner = Context(
            namespace: [group] + path, module: context.module, path: path, availability: availability,
            extensionWhere: nil, isProtocolBody: info.kind == "protocol", parentKind: info.kind,
            parentIsPropertyWrapper: isPropertyWrapper,
            parentIsOpenClass: info.kind == "class" && info.modifiers.contains { $0.name.text == "open" })
        for member in activeMembers(members) { readMember(member, context: inner) }
    }

    func append(_ read: ReadDeclaration) {
        declarations.append(read)
    }

    // MARK: Extensions

    func readExtension(_ ext: ExtensionDeclSyntax) {
        guard !Reader.hasSPI(ext.attributes), let (m, path) = resolve(ext.extendedType),
            let group = groupName(of: m)
        else { return }
        let extensionWhere = ext.genericWhereClause.map { InterfaceReading.fragment($0) }
        let availability = Reader.availabilityAttributes(ext.attributes)
        // Members of an extension of a hidden type, counted under each public alias of it (BG §6.1a).
        if m == module, path.count == 1, let aliases = hiddenTypeAliases[path[0]] {
            for member in activeMembers(ext.memberBlock.members) {
                for alias in aliases {
                    readMember(member, context: Context(
                        namespace: [group, alias], module: m, path: [alias], availability: availability,
                        extensionWhere: extensionWhere, isProtocolBody: false, parentKind: declaredTypes[path[0]],
                        parentIsPropertyWrapper: propertyWrapperTypes.contains(path[0]), parentIsOpenClass: false))
                }
            }
            return
        }
        // Members of a hidden protocol, projected onto each conformer (BG §6.1).
        if m == module, path.count == 1, hiddenProtocols.contains(path[0]) || path[0].hasPrefix("_") {
            let conformerPaths = conformers[path[0]] ?? []
            for member in activeMembers(ext.memberBlock.members) {
                for conformer in conformerPaths {
                    let kind = declaredTypes[conformer.joined(separator: ".")]
                    readMember(member, context: Context(
                        namespace: [group] + conformer, module: m, path: conformer, availability: availability,
                        extensionWhere: extensionWhere, isProtocolBody: false, parentKind: kind,
                        parentIsPropertyWrapper: false, parentIsOpenClass: false))
                }
            }
            return
        }
        guard !path.contains(where: { $0.hasPrefix("_") }) else { return }
        let kind = m == module ? declaredTypes[path.joined(separator: ".")] : nil
        let context = Context(
            namespace: [group] + path, module: m, path: path, availability: availability,
            extensionWhere: extensionWhere, isProtocolBody: false, parentKind: kind,
            // BG §7.1: `wrappedValue` stays English also for an initializer in an extension, when this
            // interface declares the extended type `@propertyWrapper` (D-0111 item 2).
            parentIsPropertyWrapper: m == module && propertyWrapperTypes.contains(path.joined(separator: ".")),
            parentIsOpenClass: false)
        for member in activeMembers(ext.memberBlock.members) { readMember(member, context: context) }
    }

    // MARK: Members

    func readMember(_ decl: DeclSyntax, context: Context) {
        // D-0057 item 4: a protocol's member alias (`FileDocument.ReadConfiguration`) is wrapped
        // like an associated type, `typealias Y = Self.E`; it is no requirement.
        if context.isProtocolBody, let alias = decl.as(TypeAliasDeclSyntax.self) {
            let name = InterfaceReading.plain(alias.name)
            guard !name.hasPrefix("_"), alias.genericParameterClause == nil else { return }
            var read = base(decl, kind: .type, english: Signature(baseName: name, argumentLabels: nil), context: context,
                            attributes: alias.attributes, modifiers: alias.modifiers)
            read.declaration.contexts = []
            read.isAssociatedType = true
            read.shapeKey = "type|" + read.declaration.namespace.path + "|" + name
            append(read)
            return
        }
        if let info = TypeInfo(decl) {
            if context.isProtocolBody { return }
            readType(decl, info, context: context)
            return
        }
        if let associated = decl.as(AssociatedTypeDeclSyntax.self) {
            guard context.isProtocolBody else { return }
            let name = InterfaceReading.plain(associated.name)
            guard !name.hasPrefix("_") else { return }
            var read = base(decl, kind: .type, english: Signature(baseName: name, argumentLabels: nil), context: context,
                            attributes: associated.attributes, modifiers: associated.modifiers)
            read.declaration.contexts = [.requirement]
            read.isAssociatedType = true
            read.shapeKey = "type|" + read.declaration.namespace.path + "|" + name
            append(read)
            return
        }
        guard let namespaceGroup = context.namespace.first, !namespaceGroup.isEmpty else { return }
        if let function = decl.as(FunctionDeclSyntax.self) {
            readFunction(function, context: context)
        } else if let initializer = decl.as(InitializerDeclSyntax.self) {
            readInitializer(initializer, context: context)
        } else if let variable = decl.as(VariableDeclSyntax.self) {
            readVariable(variable, context: context)
        } else if let subscriptDecl = decl.as(SubscriptDeclSyntax.self) {
            readSubscript(subscriptDecl, context: context)
        } else if let enumCase = decl.as(EnumCaseDeclSyntax.self) {
            readEnumCase(enumCase, context: context)
        }
    }

    func counted(_ attributes: AttributeListSyntax, _ modifiers: DeclModifierListSyntax, context: Context) -> Bool {
        guard !Reader.hasSPI(attributes) else { return false }
        return context.isProtocolBody || Reader.isPublic(modifiers)
    }

    /// A declaration with namespace, line, attributes and modifiers filled in.
    func base(
        _ decl: DeclSyntax, kind: DeclarationKind, english: Signature, context: Context,
        attributes: AttributeListSyntax, modifiers: DeclModifierListSyntax
    ) -> ReadDeclaration {
        var read = ReadDeclaration(
            declaration: InterfaceDeclaration(
                kind: kind, module: module, namespace: Namespace(context.namespace.joined(separator: ".")),
                english: english, contexts: [], skip: nil, line: line(decl)),
            declaringModule: context.module, typePath: context.path, extensionWhere: context.extensionWhere)
        read.parentKind = context.parentKind
        read.parentIsPropertyWrapper = context.parentIsPropertyWrapper
        let ownAvailability = Reader.availabilityAttributes(attributes)
        let availability = context.availability + ownAvailability
        var unsupported = unsupportedDecls.contains(decl.id)
        var copied = availability.map { InterfaceReading.fragment($0) }
        for element in attributes {
            guard let attribute = element.as(AttributeSyntax.self) else {
                unsupported = true  // `#if` inside an attribute list
                continue
            }
            let name = Reader.attributeName(attribute)
            if name == "available" { continue }
            // A call that must pass a literal (`ForEach(0..<n)`) cannot be forwarded. D-0074 item 3:
            // the SDK's attribute is the only marker of such an overload.
            if name == "_semantics", Reader.semanticsValue(attribute) == "swiftui.requires_constant_range" {
                unsupported = true
                continue
            }
            // A result builder (`@ViewBuilder var body`) shapes only the original's own body;
            // the forwarding member's body is one expression.
            if name.hasSuffix("Builder"), let first = name.split(separator: ":").last?.split(separator: ".").last?.first,
                first.isUppercase
            {
                continue
            }
            // A property wrapper on the original property (`@Binding var document`) and its
            // projection marker: the forwarding property reads and writes the wrapped value.
            if decl.is(VariableDeclSyntax.self), name == "_projectedValueProperty"
                || (name.split(separator: ":").last?.split(separator: ".").last?.first?.isUppercase ?? false)
                    && !name.hasSuffix("MainActor")
            {
                continue
            }
            // D-0057 item 1: an original that is itself disfavored is not wrapped (its wrapper,
            // disfavored too, would tie with it).
            if name == "_disfavoredOverload" {
                read.originalIsDisfavored = true
                continue
            }
            if Reader.copiedAttributes.contains(name) || name.hasSuffix("MainActor") {
                copied.append(InterfaceReading.fragment(attribute))
            } else if !Reader.droppedAttributes.contains(name) {
                unsupported = true
            }
        }
        read.attributes = copied
        for modifier in modifiers {
            let name = modifier.name.text
            switch name {
            case "static", "class":
                read.isStatic = true
                read.modifiers.append("static")
            case "mutating", "nonmutating", "consuming", "borrowing":
                read.modifiers.append(name)
            case "__consuming":
                read.modifiers.append("consuming")
            case "nonisolated":
                if modifier.detail?.detail.text == "unsafe" { continue }
                read.modifiers.append(InterfaceReading.fragment(modifier))
            case "public", "open", "final", "dynamic", "optional", "override", "required", "convenience", "weak",
                "unowned", "lazy", "indirect":
                continue
            case "internal", "private", "fileprivate", "package":
                if modifier.detail?.detail.text == "set" { continue }
                unsupported = true
            default:
                unsupported = true
            }
        }
        read.declaration.skip = skip(availability: availability)
        if read.declaration.skip == nil, unsupported { read.declaration.skip = .unsupportedFeature }
        return read
    }

    static let copiedAttributes: Set<String> = [
        "discardableResult", "preconcurrency", "_unavailableFromAsync",
        "warn_unqualified_access",
    ]
    static let droppedAttributes: Set<String> = [
        "inlinable", "_alwaysEmitIntoClient", "_transparent", "inline", "_effects", "_semantics", "_specialize",
        "_specializeExtension", "backDeployed", "_originallyDefinedIn", "objc", "nonobjc", "NSCopying", "IBAction",
        "IBOutlet", "export", "c", "abi", "unsafe", "safe", "frozen", "_fixed_layout", "_documentation",
        "_hasMissingDesignatedInitializers", "_inheritsConvenienceInitializers", "_implements", "_noMetadata",
    ]

    /// `deprecated` or `unavailable` from `@available` attributes (BG §6.3), or nil.
    func skip(availability: [AttributeSyntax]) -> UnwrappedReason? {
        var deprecated = false
        for attribute in availability {
            guard case .availability(let arguments)? = attribute.arguments else { continue }
            let texts = arguments.map { argument -> String in
                var text = InterfaceReading.fragment(argument.argument)
                if text.hasSuffix(",") { text.removeLast() }
                return text
            }
            guard let platform = texts.first else { continue }
            let rest = texts.dropFirst()
            func value(_ label: String) -> [Int]? {
                for text in rest where text.hasPrefix(label + ":") {
                    return Reader.version(String(text.dropFirst(label.count + 1)))
                }
                return nil
            }
            let bare = Set(rest)
            switch platform {
            case "*":
                if bare.contains("unavailable") { return .unavailable }
                if bare.contains("deprecated") { deprecated = true }
            case "macOS", "OSX":
                if bare.contains("unavailable") { return .unavailable }
                if let v = value("obsoleted"), !deploymentTarget.lexicographicallyPrecedes(v) { return .unavailable }
                if bare.contains("deprecated") { deprecated = true }
                if let v = value("deprecated"), !deploymentTarget.lexicographicallyPrecedes(v) { deprecated = true }
            case "swift":
                if let v = value("obsoleted"), !Reader.swiftVersion.lexicographicallyPrecedes(v) { return .unavailable }
                if let v = value("deprecated"), !Reader.swiftVersion.lexicographicallyPrecedes(v) { deprecated = true }
            default:
                break
            }
        }
        return deprecated ? .deprecated : nil
    }

    static let swiftVersion = [6]

    /// Keywords that cannot be a parameter name without backticks.
    static let reservedWords: Set<String> = [
        "as", "associatedtype", "break", "case", "catch", "class", "continue", "default", "defer", "deinit", "do",
        "else", "enum", "extension", "fallthrough", "false", "fileprivate", "for", "func", "guard", "if", "import",
        "in", "init", "inout", "internal", "is", "let", "nil", "operator", "private", "protocol", "public",
        "repeat", "rethrows", "return", "self", "Self", "static", "struct", "subscript", "super", "switch",
        "throw", "throws", "true", "try", "typealias", "var", "where", "while", "Any",
    ]

    // MARK: Parameters

    func parameters(_ clause: FunctionParameterClauseSyntax, isSubscript: Bool) -> [ReadParameter] {
        var result: [ReadParameter] = []
        for (index, parameter) in clause.parameters.enumerated() {
            let first = parameter.firstName
            let second = parameter.secondName
            let label: String
            var internalName: String
            if isSubscript, second == nil {
                label = "_"
                internalName = first.text
            } else {
                label = InterfaceReading.plain(first)
                internalName = (second ?? first).text
                // A keyword as the only name (`as: P.Type`) is a label; as a parameter name it needs
                // backticks.
                if Reader.reservedWords.contains(internalName) { internalName = "`" + internalName + "`" }
            }
            if internalName == "_" || internalName.isEmpty { internalName = "p\(index)" }
            let type = InterfaceReading.fragment(parameter.type)
            result.append(ReadParameter(
                attributes: parameter.attributes.isEmpty ? nil : InterfaceReading.fragment(parameter.attributes),
                label: label, internalName: internalName, type: type + (parameter.ellipsis.map { $0.text } ?? ""),
                defaultValue: parameter.defaultValue.map { InterfaceReading.fragment($0.value) },
                isInout: type.hasPrefix("inout "), isAutoclosure: type.contains("@autoclosure"),
                isPack: Reader.isPack(parameter.type)))
        }
        return result
    }

    /// The string argument of `@_semantics("…")`, or nil when it has not exactly one string literal.
    static func semanticsValue(_ attribute: AttributeSyntax) -> String? {
        guard case .argumentList(let list)? = attribute.arguments, list.count == 1,
            let literal = list.first?.expression.as(StringLiteralExprSyntax.self)
        else { return nil }
        var value = ""
        for segment in literal.segments {
            guard let text = segment.as(StringSegmentSyntax.self) else { return nil }
            value += text.content.text
        }
        return value
    }

    static func isPack(_ type: TypeSyntax) -> Bool {
        if type.is(PackExpansionTypeSyntax.self) { return true }
        if let attributed = type.as(AttributedTypeSyntax.self) { return isPack(attributed.baseType) }
        return false
    }

    /// Skip reasons that depend on the signature (BG §6.3), applied after availability.
    /// A parameter type that is a function type (`(T) -> U`, also behind attributes, `sending`,
    /// `inout`-free ownership words, or as `(() -> T)?`): such a last parameter may be a trailing
    /// closure.
    static func isFunctionType(_ type: String) -> Bool {
        var t = type.trimmingCharacters()
        while t.hasPrefix("@") || t.hasPrefix("sending ") || t.hasPrefix("__owned ") || t.hasPrefix("__shared ") {
            guard let space = t.firstIndex(of: " ") else { break }
            t = String(t[t.index(after: space)...])
        }
        if t.hasPrefix("("), t.hasSuffix(")?") || t.hasSuffix(")!") { t = String(t.dropFirst().dropLast(2)) }
        guard t.hasPrefix("(") else { return false }
        var depth = 0
        var previous: Character = " "
        for (i, c) in t.enumerated() {
            if c == "(" || c == "[" || c == "<" { depth += 1 }
            if c == ")" || c == "]" || (c == ">" && previous != "-") { depth -= 1 }
            previous = c
            if depth == 0, c == ")" { return t.dropFirst(i + 1).contains("->") }
        }
        return false
    }

    static func defaultInfersASharedGenericParameter(_ parameters: [ReadParameter]) -> Bool {
        func isWord(_ c: Character) -> Bool { c.isLetter || c.isNumber || c == "_" }
        for (i, p) in parameters.enumerated() {
            guard let value = p.defaultValue, value.hasPrefix("{"), isFunctionType(p.type),
                let arrow = p.type.range(of: "->", options: .backwards)
            else { continue }
            let result = p.type[arrow.upperBound...].trimmingCharacters(in: .whitespaces)
            guard !result.isEmpty, result.allSatisfy(isWord), result != "Self" else { continue }
            for (j, other) in parameters.enumerated() where j != i {
                var rest = Substring(other.type)
                while let hit = rest.range(of: result) {
                    let before = hit.lowerBound == other.type.startIndex ? nil : other.type[other.type.index(before: hit.lowerBound)]
                    let after = hit.upperBound == other.type.endIndex ? nil : other.type[hit.upperBound]
                    if !(before.map { isWord($0) || $0 == "." } ?? false), !(after.map(isWord) ?? false) { return true }
                    rest = rest[hit.upperBound...]
                }
            }
        }
        return false
    }

    func finish(_ read: inout ReadDeclaration, types: [String], variadic: Bool = false) {
        // D-0061 item 2(b): an initializer or subscript keeps the original's base name; it can be
        // called without a Yiddish label when every labelled parameter has a default, stays
        // English (`wrappedValue`), or is the last one and a function type (a trailing closure).
        if read.declaration.kind == .initializer || read.declaration.kind == .subscript {
            let parameters = read.parameters
            read.reachableWithoutALabel = parameters.indices.allSatisfy { i in
                let p = parameters[i]
                if p.label == "_" { return true }
                if p.label == "wrappedValue", read.declaration.kind == .initializer, read.parentIsPropertyWrapper {
                    return true
                }
                // D-0074 item 4: an `@autoclosure` parameter is never a trailing closure.
                return p.defaultValue != nil
                    || (i == parameters.count - 1 && Reader.isFunctionType(p.type) && !p.isAutoclosure)
            }
        }
        // An `init`/`subscript` with only `_` labels needs no rename whatever else it has (it is
        // used as is): that also holds for a disfavored one.
        if read.declaration.skip == .unsupportedFeature, read.declaration.kind == .initializer || read.declaration.kind == .subscript,
            (read.declaration.english.argumentLabels ?? []).allSatisfy({ $0 == "_" })
        {
            read.declaration.skip = .noRenameNeeded
        }
        if read.declaration.skip == nil {
            let english = read.declaration.english
            let labels = english.argumentLabels ?? []
            if read.declaration.kind == .initializer || read.declaration.kind == .subscript,
                labels.allSatisfy({ $0 == "_" })
            {
                read.declaration.skip = .noRenameNeeded
            } else if types.contains(where: { $0.contains("~Escapable") || $0.contains("@_opaqueReturnTypeOf") }) {
                read.declaration.skip = .unsupportedFeature
            } else if variadic {
                read.declaration.skip = .variadic
            }
        }
        // A closure default that the compiler would use to infer a generic parameter which another
        // parameter also names (`minimumValueLabel: () -> ValueLabel = { EmptyView() }` beside
        // `maximumValueLabel: () -> ValueLabel`): an interface may declare it, a wrapper in source
        // may not ("cannot use default expression for inference of … because it is inferrable from
        // parameters …", SE-0347). Interfaces qualify every concrete type, so a bare name is a
        // generic parameter.
        if read.declaration.skip == nil, Reader.defaultInfersASharedGenericParameter(read.parameters) {
            read.declaration.skip = .unsupportedFeature
        }
        // D-0061: a disfavored original an English call could reach through its wrapper is not
        // wrapped (its unlabelled Yiddish form works without one; task 0107).
        if read.declaration.skip == nil, read.originalIsDisfavored, read.reachableWithoutALabel {
            read.declaration.skip = .unsupportedFeature
            read.disfavoredSkip = true
        }
        read.shapeKey = [
            read.declaration.kind.rawValue, read.declaration.namespace.path, read.declaration.english.text,
            read.isStatic ? "static" : "", normalize(read.genericClause ?? ""), normalize(read.whereClause ?? ""),
            normalize(read.extensionWhere ?? ""),
        ].joined(separator: "|") + "|" + types.map(normalize).joined(separator: ",")
    }

    /// Type text without module qualification, for the shape key.
    func normalize(_ text: String) -> String {
        var tokens: [String] = []
        var current = ""
        func flush() {
            if !current.isEmpty { tokens.append(current) }
            current = ""
        }
        for character in text {
            if character.isLetter || character.isNumber || character == "_" {
                current.append(character)
            } else {
                flush()
                if character == ":", tokens.last == ":" {
                    tokens[tokens.count - 1] = "::"
                } else if character != " " {
                    tokens.append(String(character))
                }
            }
        }
        flush()
        var result: [String] = []
        var i = 0
        while i < tokens.count {
            if i + 1 < tokens.count, tokens[i + 1] == "::" {
                i += 2
                continue
            }
            if i + 1 < tokens.count, tokens[i + 1] == ".", moduleNames.contains(tokens[i]),
                result.last != "."
            {
                i += 2
                continue
            }
            // D-0057 item 2: ownership words do not make another declaration.
            if ["__shared", "__owned", "borrowing", "consuming"].contains(tokens[i]) {
                i += 1
                continue
            }
            result.append(tokens[i])
            i += 1
        }
        return result.joined(separator: " ")
    }

    // MARK: Functions

    func readFunction(_ function: FunctionDeclSyntax, context: Context) {
        guard case .identifier = function.name.tokenKind else { return }  // operators
        let name = InterfaceReading.plain(function.name)
        guard !name.hasPrefix("_"), counted(function.attributes, function.modifiers, context: context) else { return }
        let parameters = parameters(function.signature.parameterClause, isSubscript: false)
        let english = Signature(baseName: name, argumentLabels: parameters.map(\.label))
        var read = base(
            DeclSyntax(function), kind: .function, english: english, context: context,
            attributes: function.attributes, modifiers: function.modifiers)
        if context.isProtocolBody { read.declaration.contexts.append(.requirement) }
        if context.parentKind == "class" || context.parentIsOpenClass,
            function.modifiers.contains(where: { $0.name.text == "open" })
        {
            read.declaration.contexts.append(.override)
        }
        read.parameters = parameters
        read.genericClause = function.genericParameterClause.map { InterfaceReading.fragment($0) }
        read.whereClause = function.genericWhereClause.map { InterfaceReading.fragment($0) }
        if let effects = function.signature.effectSpecifiers {
            read.effects = InterfaceReading.fragment(effects)
            read.isAsync = effects.asyncSpecifier != nil
            read.isThrowing = effects.throwsClause != nil
        }
        read.result = function.signature.returnClause.map { InterfaceReading.fragment($0.type) }
        read.needsAnchor = Reader.needsAnchor(function)
        finish(&read, types: parameters.map(\.type) + [read.result ?? ""],
               variadic: function.signature.parameterClause.parameters.contains { $0.ellipsis != nil })
        append(read)
    }

    func readInitializer(_ initializer: InitializerDeclSyntax, context: Context) {
        guard counted(initializer.attributes, initializer.modifiers, context: context) else { return }
        var parameters = parameters(initializer.signature.parameterClause, isSubscript: false)
        let english = Signature(baseName: "init", argumentLabels: parameters.map(\.label))
        var read = base(
            DeclSyntax(initializer), kind: .initializer, english: english, context: context,
            attributes: initializer.attributes, modifiers: initializer.modifiers)
        if context.isProtocolBody { read.declaration.contexts.append(.requirement) }
        if initializer.modifiers.contains(where: { $0.name.text == "required" }) {
            read.declaration.contexts.append(.override)
        }
        for index in parameters.indices where parameters[index].internalName == "self" {
            parameters[index].internalName = "p\(index)"
        }
        read.parameters = parameters
        read.failable = initializer.optionalMark?.text
        read.genericClause = initializer.genericParameterClause.map { InterfaceReading.fragment($0) }
        read.whereClause = initializer.genericWhereClause.map { InterfaceReading.fragment($0) }
        if let effects = initializer.signature.effectSpecifiers {
            read.effects = InterfaceReading.fragment(effects)
            read.isAsync = effects.asyncSpecifier != nil
            read.isThrowing = effects.throwsClause != nil
        }
        finish(&read, types: parameters.map(\.type) + [read.failable ?? ""],
               variadic: initializer.signature.parameterClause.parameters.contains { $0.ellipsis != nil })
        // (D-0074 item 3: an initializer over `Range<Int>` that needs a literal range is marked by
        // `@_semantics("swiftui.requires_constant_range")`, read in `base`; no rule by type.)
        append(read)
    }

    func accessors(_ block: AccessorBlockSyntax?) -> (settable: Bool?, nonmutatingSet: Bool, getter: AccessorDeclSyntax?) {
        guard let block else { return (nil, false, nil) }
        switch block.accessors {
        case .getter:
            return (false, false, nil)
        case .accessors(let list):
            var settable = false
            var nonmutating = false
            var getter: AccessorDeclSyntax?
            for accessor in list {
                // Task 0222: a deprecated or unavailable accessor is not forwarded (a wrapper
                // `set` of `CommandLine.arguments` would call its deprecated setter).
                if skip(availability: Reader.availabilityAttributes(accessor.attributes)) != nil { continue }
                switch accessor.accessorSpecifier.text {
                // D-0057 item 3: an original assignable through any of these forwards `set`.
                case "set", "_modify", "modify", "mutate", "unsafeMutableAddress", "mutableAddressWithNativeOwner":
                    settable = true
                    if accessor.modifiers.contains(where: { $0.name.text == "nonmutating" }) { nonmutating = true }
                case "get", "_read", "read":
                    if getter == nil || accessor.accessorSpecifier.text == "get" { getter = accessor }
                default:
                    break
                }
            }
            return (settable, nonmutating, getter)
        }
    }

    func readVariable(_ variable: VariableDeclSyntax, context: Context) {
        guard counted(variable.attributes, variable.modifiers, context: context) else { return }
        let isLet = variable.bindingSpecifier.text == "let"
        let restrictedSetter = variable.modifiers.contains {
            ["internal", "private", "fileprivate", "package"].contains($0.name.text) && $0.detail?.detail.text == "set"
        }
        for binding in variable.bindings {
            guard let pattern = binding.pattern.as(IdentifierPatternSyntax.self) else { continue }
            let name = InterfaceReading.plain(pattern.identifier)
            guard !name.hasPrefix("_") else { continue }
            var read = base(
                DeclSyntax(variable), kind: .variable, english: Signature(baseName: name, argumentLabels: nil),
                context: context, attributes: variable.attributes, modifiers: variable.modifiers)
            if context.isProtocolBody { read.declaration.contexts.append(.requirement) }
            if context.parentKind == "class" || context.parentIsOpenClass,
                variable.modifiers.contains(where: { $0.name.text == "open" })
            {
                read.declaration.contexts.append(.override)
            }
            let type = binding.typeAnnotation.map { InterfaceReading.fragment($0.type) } ?? ""
            read.propertyType = type
            let (settable, nonmutating, getter) = accessors(binding.accessorBlock)
            if let settable {
                read.settable = settable && !restrictedSetter
            } else {
                // A stored property: settable when a `var` (BG §7.3).
                read.settable = !isLet && !restrictedSetter
            }
            read.nonmutatingSet = nonmutating
            if let getter {
                if let effects = getter.effectSpecifiers {
                    read.getterEffects = InterfaceReading.fragment(effects)
                    read.getterIsAsync = effects.asyncSpecifier != nil
                    read.getterThrows = effects.throwsClause != nil
                }
                read.getterModifier = getter.modifiers.first.map { $0.name.text }
                if getter.accessorSpecifier.text != "get" { read.declaration.skip = read.declaration.skip ?? .unsupportedFeature }
            }
            if type.isEmpty { read.declaration.skip = read.declaration.skip ?? .unsupportedFeature }
            finish(&read, types: [type])
            append(read)
        }
    }

    func readSubscript(_ subscriptDecl: SubscriptDeclSyntax, context: Context) {
        guard counted(subscriptDecl.attributes, subscriptDecl.modifiers, context: context) else { return }
        let parameters = parameters(subscriptDecl.parameterClause, isSubscript: true)
        let english = Signature(baseName: "subscript", argumentLabels: parameters.map(\.label))
        var read = base(
            DeclSyntax(subscriptDecl), kind: .subscript, english: english, context: context,
            attributes: subscriptDecl.attributes, modifiers: subscriptDecl.modifiers)
        if context.isProtocolBody { read.declaration.contexts.append(.requirement) }
        if context.parentKind == "class" || context.parentIsOpenClass,
            subscriptDecl.modifiers.contains(where: { $0.name.text == "open" })
        {
            read.declaration.contexts.append(.override)
        }
        read.parameters = parameters
        read.genericClause = subscriptDecl.genericParameterClause.map { InterfaceReading.fragment($0) }
        read.whereClause = subscriptDecl.genericWhereClause.map { InterfaceReading.fragment($0) }
        read.result = InterfaceReading.fragment(subscriptDecl.returnClause.type)
        let (settable, nonmutating, getter) = accessors(subscriptDecl.accessorBlock)
        read.settable = settable ?? false
        read.nonmutatingSet = nonmutating
        if let getter {
            if let effects = getter.effectSpecifiers {
                read.getterEffects = InterfaceReading.fragment(effects)
                read.getterIsAsync = effects.asyncSpecifier != nil
                read.getterThrows = effects.throwsClause != nil
            }
            read.getterModifier = getter.modifiers.first.map { $0.name.text }
            if getter.accessorSpecifier.text != "get" { read.declaration.skip = read.declaration.skip ?? .unsupportedFeature }
        }
        finish(&read, types: parameters.map(\.type) + [read.result ?? ""],
               variadic: subscriptDecl.parameterClause.parameters.contains { $0.ellipsis != nil })
        append(read)
    }

    func readEnumCase(_ enumCase: EnumCaseDeclSyntax, context: Context) {
        guard context.parentKind == "enum" || context.parentKind == nil, !Reader.hasSPI(enumCase.attributes) else { return }
        for element in enumCase.elements {
            let name = InterfaceReading.plain(element.name)
            guard !name.hasPrefix("_") else { continue }
            var parameters: [ReadParameter] = []
            if let clause = element.parameterClause {
                for (index, parameter) in clause.parameters.enumerated() {
                    let label = parameter.firstName.map { InterfaceReading.plain($0) } ?? "_"
                    var internalName = (parameter.secondName ?? parameter.firstName)?.text ?? "p\(index)"
                    if internalName == "_" { internalName = "p\(index)" }
                    let type = InterfaceReading.fragment(parameter.type)
                    parameters.append(ReadParameter(
                        attributes: nil, label: label, internalName: internalName, type: type,
                        defaultValue: parameter.defaultValue.map { InterfaceReading.fragment($0.value) },
                        isInout: false, isAutoclosure: false, isPack: false))
                }
            }
            let english = Signature(
                baseName: name, argumentLabels: element.parameterClause == nil ? nil : parameters.map(\.label))
            var read = base(
                DeclSyntax(enumCase), kind: .enumCase, english: english, context: context,
                attributes: enumCase.attributes, modifiers: enumCase.modifiers)
            read.declaration.contexts = [.enumCasePattern]
            read.parameters = parameters
            read.isStatic = true
            read.modifiers = []
            finish(&read, types: parameters.map(\.type))
            append(read)
        }
    }
}

extension String {
    func trimmingCharacters() -> String {
        var scalars = Substring(self)
        while let first = scalars.first, first == " " { scalars.removeFirst() }
        while let last = scalars.last, last == " " { scalars.removeLast() }
        return String(scalars)
    }
}
