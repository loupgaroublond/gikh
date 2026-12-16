// The per-target prepass of B→C (docs/b-to-c.md §4.9; W09 P7(d), plan Q10; D-0082 items 4 and 5):
// what converting one `.gikh` file needs to know about the other files of its target.

import SwiftParser
import SwiftSyntax

/// Why a facts file was refused: the 1-based number of the first bad line. A last line without its
/// line feed is bad; an empty text is line 1.
public enum TargetFactsError: Error, Hashable, Sendable {
    case malformed(line: Int)
}

/// What per-file B→C needs to know about the whole target (the per-target prepass).
public struct TargetFacts: Hashable, Sendable {

    /// A property of a project type that B→C writes in English (a requirement fallback).
    public struct RenamedProperty: Hashable, Sendable {
        /// The type as written in Mode B; a nested type as its path joined with `.`.
        public var type: String
        public var yiddish: String
        public var english: String

        public init(type: String, yiddish: String, english: String) {
            self.type = type
            self.yiddish = yiddish
            self.english = english
        }
    }

    public var properties: [RenamedProperty]
    /// The structs among `properties`' types that have a synthesized memberwise initializer (no
    /// `init` declared in the struct's own body), in declaration order.
    public var memberwiseTypes: [String]

    /// A member declaration of the program (D-0080; task 0120).
    public struct OwnMember: Hashable, Sendable {
        /// `func`, `init` or `var`.
        public var kind: String
        /// The Yiddish signature as the `override` rule forms it (docs/b-to-c.md §4.7):
        /// `צייכן(_:)`, `(ראם:)`, a variable's name.
        public var signature: String

        public init(kind: String, signature: String) {
            self.kind = kind
            self.signature = signature
        }
    }

    /// Every name declared at file scope or directly in a member block (of any type, extension or
    /// nested type), in any file of the target: functions, each identifier binding of a
    /// `var`/`let`, enum cases, types, typealiases, associated types. Not parameters, locals,
    /// closure parameters or generic parameters. Unique, sorted by Unicode scalar values.
    public var declaredNames: [String]
    /// Member declarations without `override` (an `init`: without `override`/`required`), in any
    /// file. Unique, sorted by kind, then signature, by scalar values.
    public var ownMembers: [OwnMember]
    /// The names of enum cases and of `static`/`class` members (variables and functions) declared
    /// in member blocks, in any file. Unique, sorted by scalar values.
    public var ownCases: [String]

    /// The label of the first parameter of every `subscript` declared in any file of the target,
    /// when it has one (`subscript(_ i: Int)` and `subscript(i: Int)` give nothing). Unique, sorted
    /// by Unicode scalar values (task 0134; D-0100 items 1 and 4).
    public var ownSubscriptLabels: [String]

    /// An `init` declared in an extension of a memberwise type, in any file, whose labels cannot
    /// be a call of the memberwise initializer (task 0135; D-0100 items 1 and 2).
    public struct ExtensionInitializer: Hashable, Sendable {
        /// The type as in ``RenamedProperty/type``.
        public var type: String
        /// The Yiddish signature as the `override` rule forms it: `(איידי:)`, `(_:איידי:)`.
        public var signature: String

        public init(type: String, signature: String) {
            self.type = type
            self.signature = signature
        }
    }

    /// Unique, sorted by type, then signature, by scalar values.
    public var extensionInitializers: [ExtensionInitializer]

    /// The labels of the tuple types and tuple literals of every file of the target (not `_`, not
    /// the parameters of a function type). No rule renames a tuple label, so a key-path component
    /// or a member access of that word may be the label (docs/b-to-c.md §4.16, §4.17 R2; task
    /// 0194). Unique, sorted by Unicode scalar values.
    public var tupleLabels: [String]
    /// The properties declared in extensions, in any file: each identifier binding of a
    /// `var`/`let` directly in an extension's body, also inside `#if` there, in every clause. Such
    /// a member of a library type wins over the wrapper of the
    /// same name (§4.17 R1; task 0193). Unique, sorted by Unicode scalar values.
    public var extensionProperties: [String]
    /// The modules that a file of the target imports (the first component of the path of an
    /// `import`, also `@testable`, `import struct M.X` and inside any clause of `#if`) and that the
    /// library does not know (``KnownModules``), as written in Mode B. An extension member of
    /// such a module is visible in every file of the target, so the label rule of
    /// docs/b-to-c.md §4.18 does not apply anywhere in the target (task 0211; D-0161 item 1).
    /// Unique, sorted by Unicode scalar values. Empty when the facts are scanned without
    /// dictionary 2. The imports of the target's plain Swift files count too (`swiftFiles` of
    /// ``scan(_:swiftFiles:dictionaries:)``, as written there; task 0213, D-0163 item 5).
    public var unknownImports: [String]

    /// A class of the target that carries the library's model macro (`@״מאָדעל`, or SwiftData's
    /// `@Model`): Mode C declares it with an ASCII name and an alias of the Yiddish one (task
    /// 0214, D-0179 item 6; docs/b-to-c.md §4.19).
    public struct Model: Hashable, Sendable {
        /// The class's name as written in Mode B.
        public var yiddish: String
        public var ascii: String

        public init(yiddish: String, ascii: String) {
            self.yiddish = yiddish
            self.ascii = ascii
        }
    }

    /// A persisted stored property of a ``Model``: Mode C declares it with the ASCII name and a
    /// forwarder with the Yiddish one.
    public struct ModelProperty: Hashable, Sendable {
        /// The model's name as written in Mode B (``Model/yiddish``).
        public var model: String
        public var yiddish: String
        public var ascii: String
        /// The property's type as written in Mode B, trimmed (B→C follows a relationship with it).
        public var type: String

        public init(model: String, yiddish: String, ascii: String, type: String) {
            self.model = model
            self.yiddish = yiddish
            self.ascii = ascii
            self.type = type
        }
    }

    /// The models of every file, in file order, then declaration order.
    public var models: [Model] = []
    /// Their persisted stored properties, in the same order.
    public var modelProperties: [ModelProperty] = []

    public init(
        properties: [RenamedProperty] = [], memberwiseTypes: [String] = [], declaredNames: [String] = [],
        ownMembers: [OwnMember] = [], ownCases: [String] = [], ownSubscriptLabels: [String] = [],
        extensionInitializers: [ExtensionInitializer] = [], tupleLabels: [String] = [],
        extensionProperties: [String] = [], unknownImports: [String] = []
    ) {
        self.unknownImports = unknownImports
        self.tupleLabels = tupleLabels
        self.extensionProperties = extensionProperties
        self.properties = properties
        self.memberwiseTypes = memberwiseTypes
        self.declaredNames = declaredNames
        self.ownMembers = ownMembers
        self.ownCases = ownCases
        self.ownSubscriptLabels = ownSubscriptLabels
        self.extensionInitializers = extensionInitializers
    }

    /// ``declaredNames`` as exact scalars.
    var declaredNameSet: Set<[Unicode.Scalar]> { Set(declaredNames.map { Array($0.unicodeScalars) }) }
    /// ``tupleLabels`` as exact scalars.
    var tupleLabelSet: Set<[Unicode.Scalar]> { Set(tupleLabels.map { Array($0.unicodeScalars) }) }
    /// ``extensionProperties`` as exact scalars.
    var extensionPropertySet: Set<[Unicode.Scalar]> { Set(extensionProperties.map { Array($0.unicodeScalars) }) }

    public static let empty = TargetFacts()

    /// The first line of a facts file.
    public static let header = "gikh-target-facts 1"

    /// The prepass over every `.gikh` file of one target, `files` as (gikh path, Mode B text) in
    /// the order given, and the target's plain Swift files `swiftFiles` (English, or Mode C), which
    /// give only their imports (task 0213, D-0163 item 5): such a file is compiled as it is, so
    /// what it declares keeps its English names and labels, and a label restored by §4.18 names
    /// it as the English program does; only a module it imports can bring a member that Mode C
    /// would call in place of the one English calls. Throws the first `.gikh` file's B→C error.
    ///
    /// A renamed property is a `let`/`var` binding with an identifier pattern, declared directly
    /// in the body of a project struct, class, enum or actor T or of an extension of T, whose
    /// name is a requirement member (a dictionary-2 `var` requirement, or a fallback-table entry)
    /// of a protocol reached, with the manifest's parents, from the conformances T lists in its
    /// declaration or in any of its extensions, in any file. A protocol that a file of the target
    /// declares is the program's own and gives nothing.
    public static func scan(
        _ files: [(path: String, text: String)], swiftFiles: [(path: String, text: String)] = [],
        dictionaries: ModeCDictionaries
    ) throws(BToCError) -> TargetFacts {
        typealias Scalars = [Unicode.Scalar]
        struct Declared {
            var type: String
            var names: [String]
        }
        var declaredTypes = Set<Scalars>()
        var inherited: [Scalars: [Scalars]] = [:]
        var declared: [Declared] = []
        var structsWithoutInitializer: [String] = []
        var declaredNames = Set<Scalars>()
        var ownMembers = Set<[Scalars]>()
        var ownCases = Set<Scalars>()
        var subscriptLabels = Set<Scalars>()
        var tupleLabels = Set<Scalars>()
        var extensionProperties = Set<Scalars>()
        var imports = Set<Scalars>()
        /// A struct's stored properties that its memberwise initializer takes, in order.
        var storedProperties: [Scalars: [StoredProperty]] = [:]
        /// `[type, signature]` of every `init` in an extension, with its labels (nil for `_`).
        var extensionInitializers: [(key: [Scalars], labels: [Scalars?])] = []
        /// The model classes of every file (task 0214).
        var models: [ModelDeclaration] = []
        let words = ModelWords(dictionaries)

        for file in files {
            let lexed: LexedModeB
            do {
                lexed = try ModeBLexer(keywords: dictionaries.keywords).lex(file.text)
            } catch {
                throw .modeB(error)
            }
            let tree = Parser.parse(source: lexed.output)
            let rules = ModeCRuleFile(tree: tree, tokens: lexed.tokens, names: ModeBRoles.parse(lexed, tree: tree).names)
            declaredTypes.formUnion(rules.declaredTypes)
            let shared = SharedDeclarations(file: rules)
            shared.walk(tree)
            declaredNames.formUnion(shared.names)
            ownMembers.formUnion(shared.members)
            ownCases.formUnion(shared.cases)
            subscriptLabels.formUnion(shared.subscriptLabels)
            tupleLabels.formUnion(shared.tupleLabels)
            extensionProperties.formUnion(shared.extensionProperties)
            imports.formUnion(shared.imports)
            models += ModelDeclaration.all(in: rules, words: words)
            for block in ModeCTypeBlock.all(in: rules) {
                let path = Array(block.path.unicodeScalars)
                if block.isExtension {
                    for member in FallbackContextRules.members(of: block.block, modeB: rules.modeB)
                    where member.kind == .initializer {
                        extensionInitializers.append(
                            ([path, member.signature], member.parameters.map { $0.first.map(rules.name) }))
                    }
                } else if block.isStruct, storedProperties[path] == nil {
                    storedProperties[path] = StoredProperty.all(in: block, file: rules)
                }
                inherited[Array(block.path.unicodeScalars), default: []] += block.inherited
                declared.append(Declared(type: block.path, names: block.properties.map { rules.modeB($0) ?? $0.text }))
                if block.isStruct, !block.declaresInitializer { structsWithoutInitializer.append(block.path) }
            }
        }
        for file in swiftFiles {
            imports.formUnion(swiftImports(file.text).map { Array($0.unicodeScalars) })
        }

        let index = RequirementIndex(dictionaries: dictionaries)
        var facts = TargetFacts()
        var renamedTypes = Set<Scalars>()
        for item in declared {
            let type = Array(item.type.unicodeScalars)
            guard let listed = inherited[type], !listed.isEmpty else { continue }
            let names = index.properties(inherited: listed, declaredTypes: declaredTypes)
            for name in item.names {
                guard let english = names[Array(name.unicodeScalars)], !HebrewText.sameScalars(english, name) else {
                    continue
                }
                let property = RenamedProperty(type: item.type, yiddish: name, english: english)
                if !facts.properties.contains(where: { $0.sameScalars(as: property) }) {
                    facts.properties.append(property)
                    renamedTypes.insert(type)
                }
            }
        }
        var seen = Set<Scalars>()
        for type in structsWithoutInitializer {
            let key = Array(type.unicodeScalars)
            if renamedTypes.contains(key), seen.insert(key).inserted { facts.memberwiseTypes.append(type) }
        }
        func text(_ scalars: Scalars) -> String { String(String.UnicodeScalarView(scalars)) }
        func sorted(_ set: Set<Scalars>) -> [String] {
            set.sorted { $0.lexicographicallyPrecedes($1) }.map(text)
        }
        facts.declaredNames = sorted(declaredNames)
        facts.ownCases = sorted(ownCases)
        facts.ownSubscriptLabels = sorted(subscriptLabels)
        facts.tupleLabels = sorted(tupleLabels)
        facts.extensionProperties = sorted(extensionProperties)
        if let manifest = dictionaries.bibliotek {
            let known = KnownModules(manifest)
            facts.unknownImports = sorted(imports.filter { !known.contains($0) })
        }
        // An `init` in an extension of a memberwise type, unless its labels could also be a call
        // of the memberwise initializer: that call keeps the English label (D-0100 item 2).
        var kept = Set<[Scalars]>()
        for initializer in extensionInitializers where seen.contains(initializer.key[0]) {
            let stored = storedProperties[initializer.key[0]] ?? []
            if !StoredProperty.couldBeMemberwise(initializer.labels, stored) { kept.insert(initializer.key) }
        }
        facts.extensionInitializers = kept
            .sorted { a, b in
                a[0] == b[0] ? a[1].lexicographicallyPrecedes(b[1]) : a[0].lexicographicallyPrecedes(b[0])
            }
            .map { ExtensionInitializer(type: text($0[0]), signature: text($0[1])) }
        facts.ownMembers = ownMembers
            .sorted { a, b in
                a[0] == b[0] ? a[1].lexicographicallyPrecedes(b[1]) : a[0].lexicographicallyPrecedes(b[0])
            }
            .map { OwnMember(kind: text($0[0]), signature: text($0[1])) }
        // Task 0214: the models and the ASCII names Mode C gives them, over the whole target. A
        // property a requirement fallback already writes in English is left to that rule.
        let required = facts.properties
        let named = ModelNames.assign(
            models.map { model in
                (
                    model.yiddish,
                    model.properties.filter { property in
                        !required.contains {
                            HebrewText.sameScalars($0.type, model.yiddish) && HebrewText.sameScalars($0.yiddish, property.yiddish)
                        }
                    }
                )
            }, naming: dictionaries.modelNaming)
        facts.models = named.models
        facts.modelProperties = named.properties
        return facts
    }

    /// The modules a plain Swift file (English, or Mode C) imports, as written there: the first
    /// component of the path of every `import`, also `@testable`, `import struct M.X`, `import
    /// M.Sub` and inside any clause of `#if`, backticks removed. Unique, sorted by scalar values.
    public static func swiftImports(_ text: String) -> [String] {
        final class Imports: SyntaxVisitor {
            var found = Set<[Unicode.Scalar]>()
            override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
                if let first = node.path.first {
                    let bare = DecoratedName(first.name.text).bare
                    if !bare.isEmpty { found.insert(Array(bare.unicodeScalars)) }
                }
                return .skipChildren
            }
        }
        let visitor = Imports(viewMode: .sourceAccurate)
        visitor.walk(Parser.parse(source: text))
        return visitor.found.sorted { $0.lexicographicallyPrecedes($1) }.map { String(String.UnicodeScalarView($0)) }
    }

    /// The file the build plugin writes and passes to every per-file command: UTF-8, `\n` line
    /// ends; the line `gikh-target-facts 1`; one line `property⟶type⟶yiddish⟶english` per renamed
    /// property; one line `memberwise⟶type` per memberwise type; then one line `declared⟶name`,
    /// `own-member⟶kind⟶signature`, `own-case⟶name`, `own-subscript⟶label` and
    /// `extension-init⟶type⟶signature` per item of the five lists; then one line
    /// `tuple-label⟶name` and `extension-property⟶name` per item of the next two; then one line
    /// `unknown-import⟶module` per item of ``unknownImports`` (task 0211); last one line
    /// `model⟶yiddish⟶ascii` per model and `model-property⟶model⟶yiddish⟶ascii⟶type` per
    /// persisted property (task 0214). Fields are
    /// escaped as in the source map (`\\`, `\t`, `\n`, `\r`). Facts without the last seven kinds are
    /// written as before they existed (D-0100 item 1).
    public var text: String {
        var text = Self.header + "\n"
        for property in properties {
            text += ["property", property.type, property.yiddish, property.english].map(SourceMap.escaped)
                .joined(separator: "\t") + "\n"
        }
        for type in memberwiseTypes { text += "memberwise\t" + SourceMap.escaped(type) + "\n" }
        for name in declaredNames { text += "declared\t" + SourceMap.escaped(name) + "\n" }
        for member in ownMembers {
            text += "own-member\t" + SourceMap.escaped(member.kind) + "\t" + SourceMap.escaped(member.signature) + "\n"
        }
        for name in ownCases { text += "own-case\t" + SourceMap.escaped(name) + "\n" }
        for label in ownSubscriptLabels { text += "own-subscript\t" + SourceMap.escaped(label) + "\n" }
        for initializer in extensionInitializers {
            text += "extension-init\t" + SourceMap.escaped(initializer.type) + "\t"
                + SourceMap.escaped(initializer.signature) + "\n"
        }
        for label in tupleLabels { text += "tuple-label\t" + SourceMap.escaped(label) + "\n" }
        for name in extensionProperties { text += "extension-property\t" + SourceMap.escaped(name) + "\n" }
        for module in unknownImports { text += "unknown-import\t" + SourceMap.escaped(module) + "\n" }
        for model in models {
            text += ["model", model.yiddish, model.ascii].map(SourceMap.escaped).joined(separator: "\t") + "\n"
        }
        for property in modelProperties {
            text += ["model-property", property.model, property.yiddish, property.ascii, property.type].map(SourceMap.escaped)
                .joined(separator: "\t") + "\n"
        }
        return text
    }

    /// The line kinds in the order they are written, with their number of fields.
    private static let lineKinds: [(name: String, fields: Int)] = [
        ("property", 3), ("memberwise", 1), ("declared", 1), ("own-member", 2), ("own-case", 1),
        ("own-subscript", 1), ("extension-init", 2), ("tuple-label", 1), ("extension-property", 1),
        ("unknown-import", 1), ("model", 2), ("model-property", 4),
    ]

    /// Reads ``text`` back. Anything else is refused: an unknown line, a wrong number of fields, an
    /// empty field, a kind out of order, an `own-member` that is no `func`, `init` or `var`.
    public static func parse(_ text: String) throws(TargetFactsError) -> TargetFacts {
        var lines: [[Unicode.Scalar]] = [[]]
        for scalar in text.unicodeScalars {
            if scalar == "\n" { lines.append([]) } else { lines[lines.count - 1].append(scalar) }
        }
        // `lines.last` is what follows the last line feed: empty in a well-formed file.
        guard lines.count >= 2, lines[0].elementsEqual(header.unicodeScalars) else {
            throw .malformed(line: 1)
        }
        var facts = TargetFacts()
        var section = 0
        for number in 1..<(lines.count - 1) {
            let fields = lines[number].split(separator: "\t", omittingEmptySubsequences: false)
            var values: [String] = []
            for field in fields.dropFirst() {
                guard let value = SourceMap.unescaped(field), !value.isEmpty else { throw .malformed(line: number + 1) }
                values.append(value)
            }
            let kind = String(String.UnicodeScalarView(fields[0]))
            guard let index = lineKinds.firstIndex(where: { $0.name == kind }), index >= section,
                values.count == lineKinds[index].fields
            else { throw .malformed(line: number + 1) }
            section = index
            switch index {
            case 0: facts.properties.append(RenamedProperty(type: values[0], yiddish: values[1], english: values[2]))
            case 1: facts.memberwiseTypes.append(values[0])
            case 2: facts.declaredNames.append(values[0])
            case 3:
                guard ["func", "init", "var"].contains(values[0]) else { throw .malformed(line: number + 1) }
                facts.ownMembers.append(OwnMember(kind: values[0], signature: values[1]))
            case 4: facts.ownCases.append(values[0])
            case 5: facts.ownSubscriptLabels.append(values[0])
            case 6: facts.extensionInitializers.append(ExtensionInitializer(type: values[0], signature: values[1]))
            case 7: facts.tupleLabels.append(values[0])
            case 8: facts.extensionProperties.append(values[0])
            case 9: facts.unknownImports.append(values[0])
            case 10: facts.models.append(Model(yiddish: values[0], ascii: values[1]))
            default:
                facts.modelProperties.append(
                    ModelProperty(model: values[0], yiddish: values[1], ascii: values[2], type: values[3]))
            }
        }
        guard lines[lines.count - 1].isEmpty else { throw .malformed(line: lines.count) }
        return facts
    }
}

extension TargetFacts.RenamedProperty {
    fileprivate func sameScalars(as other: TargetFacts.RenamedProperty) -> Bool {
        HebrewText.sameScalars(type, other.type) && HebrewText.sameScalars(yiddish, other.yiddish)
            && HebrewText.sameScalars(english, other.english)
    }
}

/// A stored property of a struct as its memberwise initializer sees it.
private struct StoredProperty {
    typealias Scalars = [Unicode.Scalar]
    var name: Scalars
    /// The call may leave the argument out (a default value, an optional type); also assumed for a
    /// property with an attribute or `lazy`, where this scan cannot tell.
    var canBeOmitted: Bool

    /// The properties the memberwise initializer of `block` takes, in order: not `static`, not
    /// computed, not a `let` with a value.
    static func all(in block: ModeCTypeBlock, file: ModeCRuleFile) -> [StoredProperty] {
        var result: [StoredProperty] = []
        for member in block.members {
            guard let variable = member.as(VariableDeclSyntax.self) else { continue }
            let modifiers = variable.modifiers.map(\.name.tokenKind)
            if modifiers.contains(.keyword(.static)) || modifiers.contains(.keyword(.class)) { continue }
            let isLet = variable.bindingSpecifier.tokenKind == .keyword(.let)
            let unclear = !variable.attributes.isEmpty || modifiers.contains(.keyword(.lazy))
            for binding in variable.bindings {
                guard let pattern = binding.pattern.as(IdentifierPatternSyntax.self) else { continue }
                if let accessors = binding.accessorBlock {
                    // Observers leave the property stored; anything else makes it computed.
                    guard case .accessors(let list) = accessors.accessors,
                        list.allSatisfy({
                            $0.accessorSpecifier.tokenKind == .keyword(.willSet)
                                || $0.accessorSpecifier.tokenKind == .keyword(.didSet)
                        })
                    else { continue }
                }
                if isLet, binding.initializer != nil { continue }
                let type = binding.typeAnnotation?.type
                let isOptional =
                    type?.is(OptionalTypeSyntax.self) == true || type?.is(ImplicitlyUnwrappedOptionalTypeSyntax.self) == true
                    || type?.as(IdentifierTypeSyntax.self)?.name.text == "Optional"
                result.append(
                    StoredProperty(
                        name: file.name(pattern.identifier),
                        canBeOmitted: unclear || (!isLet && (binding.initializer != nil || isOptional))))
            }
        }
        return result
    }

    /// Whether a call with these argument labels (nil: no label) could be the memberwise
    /// initializer over `stored`: the labels are the properties in order, leaving out only
    /// properties that can be omitted.
    static func couldBeMemberwise(_ labels: [Scalars?], _ stored: [StoredProperty]) -> Bool {
        var next = stored.startIndex
        for label in labels {
            guard let label else { return false }
            while next < stored.endIndex, stored[next].name != label {
                guard stored[next].canBeOmitted else { return false }
                next += 1
            }
            guard next < stored.endIndex else { return false }
            next += 1
        }
        return stored[next...].allSatisfy(\.canBeOmitted)
    }
}

/// What one file declares that other files of its target can refer to (D-0080 item 1).
private final class SharedDeclarations: SyntaxVisitor {
    typealias Scalars = [Unicode.Scalar]
    let file: ModeCRuleFile
    var names = Set<Scalars>()
    /// `[kind, signature]` pairs.
    var members = Set<[Scalars]>()
    var cases = Set<Scalars>()
    /// The first-parameter labels of the subscripts.
    var subscriptLabels = Set<Scalars>()
    /// The labels of tuple types and tuple literals, anywhere in the file.
    var tupleLabels = Set<Scalars>()
    /// The properties declared in extensions (`OwnNames.extensionProperties`).
    var extensionProperties = Set<Scalars>()
    /// The imported modules (`KnownModules.imports`).
    var imports = Set<Scalars>()

    init(file: ModeCRuleFile) {
        self.file = file
        super.init(viewMode: .sourceAccurate)
    }

    /// Declared at file scope or directly in a member block (also inside `#if` there).
    private func isShared(_ node: some SyntaxProtocol) -> Bool {
        var current = Syntax(node)
        while let parent = current.parent {
            if parent.is(SourceFileSyntax.self) || parent.is(MemberBlockSyntax.self) { return true }
            guard parent.is(CodeBlockItemSyntax.self) || parent.is(CodeBlockItemListSyntax.self)
                || parent.is(MemberBlockItemSyntax.self) || parent.is(MemberBlockItemListSyntax.self)
                || parent.is(IfConfigDeclSyntax.self) || parent.is(IfConfigClauseListSyntax.self)
                || parent.is(IfConfigClauseSyntax.self)
            else { return false }
            current = parent
        }
        return false
    }

    private func declare(_ token: TokenSyntax, in node: some SyntaxProtocol) {
        if isShared(node) { names.insert(file.name(token)) }
    }

    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name, in: node)
        return .visitChildren
    }
    override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
        if isShared(node) {
            for binding in node.bindings {
                for token in binding.pattern.tokens(viewMode: .sourceAccurate)
                where token.keyPathInParent == \IdentifierPatternSyntax.identifier {
                    names.insert(file.name(token))
                }
            }
        }
        return .visitChildren
    }
    override func visit(_ node: EnumCaseElementSyntax) -> SyntaxVisitorContinueKind {
        names.insert(file.name(node.name))
        cases.insert(file.name(node.name))
        return .visitChildren
    }
    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name, in: node)
        return .visitChildren
    }
    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name, in: node)
        return .visitChildren
    }
    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name, in: node)
        return .visitChildren
    }
    override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name, in: node)
        return .visitChildren
    }
    override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name, in: node)
        return .visitChildren
    }
    override func visit(_ node: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name, in: node)
        return .visitChildren
    }
    override func visit(_ node: AssociatedTypeDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name, in: node)
        return .visitChildren
    }

    override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
        if let module = KnownModules.module(of: node, in: file) { imports.insert(module) }
        return .skipChildren
    }

    override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
        extensionProperties.formUnion(OwnNames.extensionProperties(of: node, in: file))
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

    override func visit(_ node: SubscriptDeclSyntax) -> SyntaxVisitorContinueKind {
        // A subscript parameter has a label only when it is written with two names.
        if let first = node.parameterClause.parameters.first, first.secondName != nil,
            first.firstName.tokenKind != .wildcard
        {
            subscriptLabels.insert(file.name(first.firstName))
        }
        return .visitChildren
    }

    override func visit(_ node: MemberBlockSyntax) -> SyntaxVisitorContinueKind {
        for member in FallbackContextRules.members(of: node, modeB: file.modeB) {
            if !member.overrides {
                members.insert([Array(member.kind.rawValue.unicodeScalars), member.signature])
            }
            if member.isStatic, let name = member.name { cases.insert(file.name(name)) }
        }
        return .visitChildren
    }
}
