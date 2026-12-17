// B→C's rule for SwiftData models (docs/b-to-c.md §4.19; task 0214; D-0179 item 6, the "forwarder";
// the implementation's choices: D-0183). Core Data takes an entity's and an attribute's name from
// the Swift class and stored property and aborts on a name that is not ASCII, so in Mode C:
//
//  * a class with the library's model macro is declared with an ASCII name, and
//    `; typealias <Yiddish> = <ASCII>` follows its closing brace on the same line;
//  * each persisted stored property is declared with an ASCII name, and
//    `; var <Yiddish>: <type> { get { <ASCII> } set { <ASCII> = newValue } }` follows it on the same line;
//  * the ASCII name is written where SwiftData reads the name: a type position naming the model
//    (a key path's root only where SwiftData reads the key path), `self.<property>` and a bare `<property>` in the model's own
//    initializers, a member in the body of `#Predicate`, a key-path component given to
//    `SortDescriptor`, `FetchDescriptor`, `@Query`/`Query`, `@Relationship`, `#Index`, `#Unique`;
//  * everything else keeps the Yiddish name and goes through the alias and the forwarders.
//
// Mode C keeps Mode B's lines. Every rename is a `fallback` map entry and the inserted texts are
// map entries with an empty `gikhText`, so C→B gives Mode B back. swift-syntax types never appear
// in the public API.

import SwiftSyntax

/// Where B→C takes the ASCII names of SwiftData models from (task 0214; D-0183 items 1 and 2), in
/// this order: the project's names table (`לעקסיקאן.yaml`: the model in namespace `module`, a
/// property in `module.<the model's ASCII name>`), then the lexicon's English reading of the name
/// (the name B→A would write), then the fixed spelling (``ModelNames/fixed(_:isType:)``).
public struct ModelNaming: Sendable {
    public enum LexiconSource: Sendable {
        /// No lexicon reading.
        case none
        /// The compiled lexicon (the build plugin's, `gikh compile`'s, `gikh to-hybrid`'s).
        case compiled
        case given(Lexicon)
    }

    public var project: [DictionaryEntry]
    /// The English module name the project's names table uses (`--module`).
    public var module: String?
    public var lexicon: LexiconSource

    public init(project: [DictionaryEntry] = [], module: String? = nil, lexicon: LexiconSource = .none) {
        self.project = project
        self.module = module
        self.lexicon = lexicon
    }
}

enum ModelNames {
    typealias Scalars = [Unicode.Scalar]

    /// The class of the fallback report's rows of this rule (D-0183 item 6).
    static let fallbackClass = "model-name"
    static let task = "0214"

    /// The ASCII names of the models and of their persisted properties, over the models given (all
    /// of the target's, in order). A candidate (names table, else lexicon) is used when it is a
    /// usable identifier and no other model (for a model) or no other property of the same model
    /// (for a property) has the same candidate, compared without case (Core Data's SQLite store
    /// upper-cases its column and table names); otherwise, for every one of those that clash, the
    /// fixed spelling.
    static func assign(
        _ models: [(yiddish: String, properties: [ModelDeclaration.Property])], naming: ModelNaming
    ) -> (models: [TargetFacts.Model], properties: [TargetFacts.ModelProperty]) {
        var unique: [(yiddish: String, properties: [ModelDeclaration.Property])] = []
        for model in models where !unique.contains(where: { HebrewText.sameScalars($0.yiddish, model.yiddish) }) {
            unique.append(model)
        }
        guard !unique.isEmpty else { return ([], []) }
        let reader = Reader(naming.lexicon)
        func fromProject(_ namespace: String?, _ yiddish: String) -> String? {
            guard let namespace else { return nil }
            return naming.project.first {
                $0.namespace.path == namespace && $0.yiddish.argumentLabels == nil
                    && HebrewText.sameScalars($0.yiddish.baseName, yiddish)
            }?.english.baseName
        }
        func candidates(_ names: [String], namespace: String?) -> [String?] {
            var found = names.map { name -> String? in
                guard let candidate = fromProject(namespace, name) ?? reader.english(name), usable(candidate) else { return nil }
                return candidate
            }
            var count: [String: Int] = [:]
            for candidate in found.compactMap({ $0 }) { count[candidate.lowercased(), default: 0] += 1 }
            for index in found.indices where found[index].map({ count[$0.lowercased()]! > 1 }) == true { found[index] = nil }
            return found
        }
        let classNames = candidates(unique.map(\.yiddish), namespace: naming.module)
        var result: (models: [TargetFacts.Model], properties: [TargetFacts.ModelProperty]) = ([], [])
        for (model, candidate) in zip(unique, classNames) {
            let ascii = candidate ?? fixed(model.yiddish, isType: true)
            result.models.append(TargetFacts.Model(yiddish: model.yiddish, ascii: ascii))
            var properties: [ModelDeclaration.Property] = []
            for property in model.properties where !properties.contains(where: { HebrewText.sameScalars($0.yiddish, property.yiddish) }) {
                properties.append(property)
            }
            let names = candidates(properties.map(\.yiddish), namespace: naming.module.map { $0 + "." + ascii })
            for (property, name) in zip(properties, names) {
                result.properties.append(
                    TargetFacts.ModelProperty(
                        model: model.yiddish, yiddish: property.yiddish, ascii: name ?? fixed(property.yiddish, isType: false),
                        type: property.type))
            }
        }
        return result
    }

    /// The lexicon's English reading of a whole name, as B→A reads names (`ABWords`); nil when a
    /// word has no reading or several.
    private struct Reader {
        let words: ABWords?

        init(_ source: ModelNaming.LexiconSource) {
            let lexicon: Lexicon?
            switch source {
            case .none: lexicon = nil
            case .compiled: lexicon = CompiledLexicon.lexicon
            case .given(let given): lexicon = given
            }
            words = lexicon.map {
                ABWords(lexicon: $0, spelling: ABSpelling(spellings: SpellingTable.compiled, keywords: KeywordTable.compiled))
            }
        }

        func english(_ name: String) -> String? {
            guard let words else { return nil }
            let conversion = words.toEnglish(name)
            return conversion.issues.isEmpty ? conversion.text : nil
        }
    }

    /// An ASCII Swift identifier that is no keyword (and none of `Type`, `Self`, `Any`, `Protocol`).
    static func usable(_ name: String) -> Bool {
        guard let first = name.unicodeScalars.first, first.isASCII, first == "_" || first.properties.isAlphabetic else {
            return false
        }
        return name.unicodeScalars.allSatisfy { $0.isASCII && ($0 == "_" || $0.properties.isAlphabetic || ("0"..."9").contains($0)) }
            && !swiftKeywords.contains(name) && name != "_"
    }

    static let swiftKeywords: Set<String> = [
        "associatedtype", "borrowing", "class", "consuming", "deinit", "enum", "extension", "fileprivate", "func",
        "import", "init", "inout", "internal", "let", "nonisolated", "open", "operator", "package", "private",
        "precedencegroup", "protocol", "public", "rethrows", "static", "struct", "subscript", "typealias", "var",
        "break", "case", "catch", "continue", "default", "defer", "do", "else", "fallthrough", "for", "guard", "if", "in",
        "repeat", "return", "throw", "switch", "where", "while", "Any", "as", "await", "false", "is", "nil", "self", "Self",
        "super", "throws", "true", "try", "Type", "Protocol", "some", "any",
    ]

    /// The fixed spelling (D-0183 item 2): `Y_` (a model) or `y_` (a property), then one code per
    /// Unicode scalar of the Yiddish name, the codes joined by `_`. A code is lower case and has no
    /// `_`, so the spelling reads back scalar by scalar and two names that differ only in case
    /// never meet (SQLite compares names without case): the letters by their usual romanization
    /// (`ט` `t`, `ח` `kh`, a final form with `f`: `ך` `kf`), the ligatures `װ` `vv`, `ױ` `oy`,
    /// `ײ` `ey`, the signs `״` `gs`, `־` `mk`, `׳` `gr`, the points `ַ` `pt`, `ָ` `km`, `ּ` `dg`,
    /// `ֿ` `rf`, `ִ` `hq`, a digit as itself, an ASCII letter as `c` + `u`/`l` + the letter in
    /// lower case, any other scalar as `x` + its hexadecimal value. `טיטל` → `y_t_y_t_l`.
    static func fixed(_ yiddish: String, isType: Bool) -> String {
        var codes = [isType ? "Y" : "y"]
        for scalar in yiddish.unicodeScalars {
            if let code = fixedCodes[scalar.value] {
                codes.append(code)
            } else if scalar.isASCII, ("0"..."9").contains(scalar) {
                codes.append(String(scalar))
            } else if scalar.isASCII, scalar.properties.isAlphabetic {
                codes.append((scalar.properties.isUppercase ? "cu" : "cl") + String(scalar).lowercased())
            } else {
                codes.append("x" + String(scalar.value, radix: 16))
            }
        }
        return codes.joined(separator: "_")
    }


    private static let fixedCodes: [UInt32: String] = [
        0x05D0: "a", 0x05D1: "b", 0x05D2: "g", 0x05D3: "d", 0x05D4: "h", 0x05D5: "u", 0x05D6: "z", 0x05D7: "kh",
        0x05D8: "t", 0x05D9: "y", 0x05DA: "kf", 0x05DB: "k", 0x05DC: "l", 0x05DD: "mf", 0x05DE: "m", 0x05DF: "nf",
        0x05E0: "n", 0x05E1: "s", 0x05E2: "e", 0x05E3: "ff", 0x05E4: "p", 0x05E5: "tsf", 0x05E6: "ts", 0x05E7: "q",
        0x05E8: "r", 0x05E9: "sh", 0x05EA: "th", 0x05F0: "vv", 0x05F1: "oy", 0x05F2: "ey", 0x05F4: "gs", 0x05BE: "mk",
        0x05F3: "gr", 0x05B7: "pt", 0x05B8: "km", 0x05BC: "dg", 0x05BF: "rf", 0x05B4: "hq",
    ]
}

/// The English names B→C reads attributes, macros and calls by: dictionary 5's macros (the
/// library's and the English-written ones) and dictionary 2's `SortDescriptor` and
/// `FetchDescriptor`. A name not in it is read as written (an English `@Model`).
struct ModelWords {
    typealias Scalars = [Unicode.Scalar]
    private var english: [Scalars: String] = [:]
    /// The Yiddish names of a `Model` macro that is not SwiftData's (D-0183 point 11).
    private var otherModelMacros: Set<Scalars> = []

    init(_ dictionaries: ModeCDictionaries) {
        for entry in dictionaries.macros
        where entry.keepsName || entry.entry.namespace == MacroSelectorDictionary.macroNamespace {
            let name = Array(entry.entry.yiddish.baseName.unicodeScalars)
            english[name] = entry.entry.english.baseName
            if entry.entry.english.baseName == "Model" && entry.module != "SwiftData" { otherModelMacros.insert(name) }
        }
        for entry in dictionaries.bibliotek?.entries ?? []
        where entry.kind == .type && ["SortDescriptor", "FetchDescriptor"].contains(entry.english.baseName) {
            english[Array(entry.yiddish.baseName.unicodeScalars)] = entry.english.baseName
        }
    }

    func english(_ token: TokenSyntax, in file: ModeCRuleFile) -> String {
        let name = file.name(token)
        return english[name] ?? String(String.UnicodeScalarView(name))
    }

    /// Whether `attribute` is SwiftData's model macro: the library's (an entry of module SwiftData) or `@Model`
    /// written in English. A `Model` macro of another module is not (Core Data's names are what the rule is for).
    func isModelMacro(_ attribute: AttributeSyntax, in file: ModeCRuleFile) -> Bool {
        guard let name = attribute.attributeName.as(IdentifierTypeSyntax.self)?.name else { return false }
        return english(name, in: file) == "Model" && !otherModelMacros.contains(file.name(name))
    }

    /// The English name of an attribute, nil for one that is not a plain name.
    func attribute(_ attribute: AttributeSyntax, in file: ModeCRuleFile) -> String? {
        attribute.attributeName.as(IdentifierTypeSyntax.self).map { english($0.name, in: file) }
    }
}

/// A class with the model macro, as one file declares it.
struct ModelDeclaration {
    struct Property {
        var yiddish: String
        /// The type as written (the parse text, trimmed).
        var type: String
        var name: TokenSyntax
        var declaration: VariableDeclSyntax
    }

    var yiddish: String
    var node: ClassDeclSyntax
    /// The persisted stored properties: each `var` directly in the class's body with one binding,
    /// an identifier pattern and a type annotation, no accessor but `willSet`/`didSet`, not
    /// `static`, `class` or `lazy`, without `@Transient`.
    var properties: [Property]
    /// Persisted `var`s without a type annotation: the forwarder cannot be written, so B→C puts an
    /// `#error` on their line rather than leave a Yiddish attribute name for Core Data to abort on.
    var untyped: [VariableDeclSyntax] = []

    static func all(in file: ModeCRuleFile, words: ModelWords) -> [ModelDeclaration] {
        final class Finder: SyntaxVisitor {
            let file: ModeCRuleFile
            let words: ModelWords
            var found: [ModelDeclaration] = []
            var untyped: [VariableDeclSyntax] = []
            init(file: ModeCRuleFile, words: ModelWords) {
                self.file = file
                self.words = words
                super.init(viewMode: .sourceAccurate)
            }
            override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
                let isModel = node.attributes.contains {
                    $0.as(AttributeSyntax.self).map { words.isModelMacro($0, in: file) } ?? false
                }
                if isModel {
                    untyped = []
                    let properties = node.memberBlock.members.compactMap { property($0.decl) }
                    found.append(
                        ModelDeclaration(
                            yiddish: file.modeB(node.name) ?? node.name.text, node: node, properties: properties,
                            untyped: untyped))
                }
                return .visitChildren
            }
            private func property(_ decl: DeclSyntax) -> Property? {
                guard let variable = decl.as(VariableDeclSyntax.self), variable.bindingSpecifier.tokenKind == .keyword(.var),
                    variable.bindings.count == 1, let binding = variable.bindings.first,
                    let pattern = binding.pattern.as(IdentifierPatternSyntax.self), let name = file.modeB(pattern.identifier)
                else { return nil }
                let modifiers = variable.modifiers.map(\.name.tokenKind)
                if modifiers.contains(.keyword(.static)) || modifiers.contains(.keyword(.class))
                    || modifiers.contains(.keyword(.lazy))
                {
                    return nil
                }
                if variable.attributes.contains(where: {
                    $0.as(AttributeSyntax.self).flatMap { words.attribute($0, in: file) } == "Transient"
                }) {
                    return nil
                }
                if let accessors = binding.accessorBlock {
                    guard case .accessors(let list) = accessors.accessors,
                        list.allSatisfy({
                            $0.accessorSpecifier.tokenKind == .keyword(.willSet) || $0.accessorSpecifier.tokenKind == .keyword(.didSet)
                        })
                    else { return nil }
                }
                guard let type = binding.typeAnnotation?.type else {
                    untyped.append(variable)
                    return nil
                }
                return Property(yiddish: name, type: type.trimmedDescription, name: pattern.identifier, declaration: variable)
            }
        }
        let finder = Finder(file: file, words: words)
        finder.walk(file.tree)
        return finder.found
    }
}

/// The rule itself: what it rewrites and inserts in one file.
enum ModelRules {
    typealias Scalars = [Unicode.Scalar]

    /// The models B→C knows while converting a file: the target's (the facts) and the file's own.
    struct Table {
        /// Yiddish model name → ASCII name.
        var models: [Scalars: String] = [:]
        /// Yiddish model name → Yiddish property name → (ASCII name, type as written).
        var properties: [Scalars: [Scalars: (ascii: String, type: String)]] = [:]
        /// Yiddish property name → the ASCII names it has in any model.
        var byName: [Scalars: Set<String>] = [:]

        init(models: [TargetFacts.Model], properties: [TargetFacts.ModelProperty]) {
            for model in models { self.models[Array(model.yiddish.unicodeScalars)] = model.ascii }
            for property in properties {
                let name = Array(property.yiddish.unicodeScalars)
                self.properties[Array(property.model.unicodeScalars), default: [:]][name] = (property.ascii, property.type)
                byName[name, default: []].insert(property.ascii)
            }
        }

        /// The model a property's type names: `M`, `M?`, `M!`, `[M]`, `[M]?`, `Array<M>`.
        func model(ofType type: String) -> Scalars? {
            var text = Substring(type.filter { !$0.isWhitespace })
            while let last = text.last, last == "?" || last == "!" { text = text.dropLast() }
            if text.hasPrefix("["), text.hasSuffix("]") { text = text.dropFirst().dropLast() }
            if text.hasPrefix("Array<"), text.hasSuffix(">") { text = text.dropFirst("Array<".count).dropLast() }
            while let last = text.last, last == "?" || last == "!" { text = text.dropLast() }
            let name = Array(text.unicodeScalars)
            return models[name] == nil ? nil : name
        }

        /// The ASCII name of property `name` of `model`, or, when the model is not known, the one
        /// ASCII name every model gives that property name. Nil: no rename.
        func ascii(_ name: Scalars, of model: Scalars?) -> (ascii: String, type: String?)? {
            if let model {
                return properties[model]?[name].map { ($0.ascii, $0.type) }
            }
            guard let names = byName[name], names.count == 1, let only = names.first else { return nil }
            let types = Set(properties.values.compactMap { $0[name]?.type })
            return (only, types.count == 1 ? types.first : nil)
        }
    }

    static func plan(file: ModeCRuleFile, dictionaries: ModeCDictionaries, current: ModeCPlan) -> ModeCPlan {
        let words = ModelWords(dictionaries)
        let local = ModelDeclaration.all(in: file, words: words)
        var models = dictionaries.hasTargetFacts ? dictionaries.targetFacts.models : []
        var properties = dictionaries.hasTargetFacts ? dictionaries.targetFacts.modelProperties : []
        // The file's own models that the facts do not have (no facts, or facts of other files).
        let missing = local.filter { model in !models.contains { HebrewText.sameScalars($0.yiddish, model.yiddish) } }
        if !missing.isEmpty {
            let named = ModelNames.assign(
                missing.map { model in
                    (model.yiddish, model.properties.filter { property in file.index(of: property.name).map { current.rewrites[$0] == nil } ?? false })
                }, naming: dictionaries.modelNaming)
            models += named.models
            properties += named.properties
        }
        guard !models.isEmpty else { return ModeCPlan() }
        let table = Table(models: models, properties: properties)
        let visitor = Visitor(file: file, table: table, words: words, implicit: ImplicitNames(dictionaries.macros))
        visitor.walk(file.tree)
        var plan = visitor.plan

        // The inserted texts, once every rename is known: the alias after each model's closing
        // brace, the forwarder after each persisted property's declaration.
        /// The Mode C text of `node`, and a report row for each English name a rule wrote in it.
        func modeC(_ node: some SyntaxProtocol) -> (text: String, reports: [ModeCPlan.Insertion.Report]) {
            let tokens = Array(node.tokens(viewMode: .sourceAccurate))
            var text = ""
            var reports: [ModeCPlan.Insertion.Report] = []
            for (position, token) in tokens.enumerated() {
                if position > 0 { text += token.leadingTrivia.description }
                if let index = file.index(of: token), let rewrite = current.rewrites[index] ?? plan.rewrites[index] {
                    text += rewrite.text
                    if rewrite.kind == .fallback {
                        reports.append(
                            ModeCPlan.Insertion.Report(
                                english: rewrite.text, yiddish: file.tokens[index].text, fallbackClass: rewrite.fallbackClass,
                                task: rewrite.task))
                    }
                } else {
                    text += token.text
                }
                if position < tokens.count - 1 { text += token.trailingTrivia.description }
            }
            return (text, reports)
        }
        func report(_ english: String, _ yiddish: String) -> ModeCPlan.Insertion.Report {
            ModeCPlan.Insertion.Report(english: english, yiddish: yiddish, fallbackClass: ModelNames.fallbackClass, task: ModelNames.task)
        }
        func insert(after token: TokenSyntax, _ insertion: ModeCPlan.Insertion) {
            guard let index = file.tokenIndex(endingAt: token) else { return }
            plan.after[index, default: []].append(insertion)
        }
        for model in local {
            let name = Array(model.yiddish.unicodeScalars)
            guard let ascii = table.models[name], let classIndex = file.index(of: model.node.name) else { continue }
            plan.rewrite(classIndex, to: ascii, in: file, fallbackClass: ModelNames.fallbackClass, task: ModelNames.task)
            // A name that is its own ASCII name (written in Latin in Mode B) is neither renamed nor
            // aliased nor forwarded: the alias or forwarder would redeclare it (task 0183).
            let aliased = !HebrewText.sameScalars(model.yiddish, ascii)
            let access = model.node.modifiers.compactMap { modifier -> String? in
                switch modifier.name.tokenKind {
                case .keyword(.public), .keyword(.open): return "public "
                case .keyword(.package): return "package "
                case .keyword(.internal): return "internal "
                case .keyword(.fileprivate): return "fileprivate "
                case .keyword(.private): return modifier.detail == nil ? "private " : nil
                default: return nil
                }
            }.joined()
            if aliased {
                insert(
                    after: model.node.memberBlock.rightBrace,
                    ModeCPlan.Insertion(
                        text: "; \(access)typealias \(model.yiddish) = \(ascii)", kind: .text,
                        fallbackClass: ModelNames.fallbackClass, task: ModelNames.task, reports: [report(ascii, model.yiddish)]))
            }
            for variable in model.untyped {
                guard let last = variable.lastToken(viewMode: .sourceAccurate) else { continue }
                insert(
                    after: last,
                    ModeCPlan.Insertion(
                        text: "; #error(\"a stored property of a SwiftData model needs a type annotation in Gikh (D-0183 point 10)\")",
                        kind: .text, fallbackClass: ModelNames.fallbackClass, task: ModelNames.task))
            }
            for property in model.properties {
                guard let index = file.index(of: property.name), current.rewrites[index] == nil,
                    let entry = table.properties[name]?[Array(property.yiddish.unicodeScalars)],
                    let binding = property.declaration.bindings.first, let type = binding.typeAnnotation?.type,
                    let last = property.declaration.lastToken(viewMode: .sourceAccurate),
                    !HebrewText.sameScalars(property.yiddish, entry.ascii)
                else { continue }
                plan.rewrite(index, to: entry.ascii, in: file, fallbackClass: ModelNames.fallbackClass, task: ModelNames.task)
                let modifiers = property.declaration.modifiers.map { modeC($0) }
                let typeText = modeC(type)
                let text =
                    "; \(modifiers.map { $0.text + " " }.joined())var \(property.yiddish): \(typeText.text) { get { \(entry.ascii) } set { \(entry.ascii) = newValue } }"
                insert(
                    after: last,
                    ModeCPlan.Insertion(
                        text: text, kind: .text, fallbackClass: ModelNames.fallbackClass, task: ModelNames.task,
                        reports: modifiers.flatMap(\.reports) + typeText.reports
                            + [
                                report(entry.ascii, property.yiddish), report(entry.ascii, property.yiddish),
                                report("newValue", property.yiddish),
                            ]))
            }
        }
        return plan
    }

    private final class Visitor: SyntaxVisitor {
        let file: ModeCRuleFile
        let table: Table
        let words: ModelWords
        let implicit: ImplicitNames
        var plan = ModeCPlan()

        init(file: ModeCRuleFile, table: Table, words: ModelWords, implicit: ImplicitNames) {
            self.file = file
            self.table = table
            self.words = words
            self.implicit = implicit
            super.init(viewMode: .sourceAccurate)
        }

        private func rename(_ token: TokenSyntax, to ascii: String) {
            guard let index = file.index(of: token) else { return }
            plan.rewrite(index, to: ascii, in: file, fallbackClass: ModelNames.fallbackClass, task: ModelNames.task)
        }

        // MARK: A type that names a model (not a key path's root)

        override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
            if node.keyPathInParent != \KeyPathExprSyntax.root, let ascii = table.models[file.name(node.name)] {
                rename(node.name, to: ascii)
            }
            return .visitChildren
        }

        // MARK: The model's own initializers

        override func visit(_ node: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
            guard let body = node.body, let model = enclosingModel(of: node), let properties = table.properties[model] else {
                return .visitChildren
            }
            for token in body.tokens(viewMode: .sourceAccurate) {
                let name = file.name(token)
                guard let property = properties[name] else { continue }
                if token.keyPathInParent == \DeclReferenceExprSyntax.baseName,
                    let reference = token.parent?.as(DeclReferenceExprSyntax.self),
                    reference.keyPathInParent == \MemberAccessExprSyntax.declName,
                    let access = reference.parent?.as(MemberAccessExprSyntax.self),
                    access.base?.as(DeclReferenceExprSyntax.self)?.baseName.tokenKind == .keyword(.self)
                {
                    rename(token, to: property.ascii)
                } else if let reference = ModeCScope.isBareReference(token),
                    !ModeCScope.isShadowed(reference, name: name, in: file, implicit: implicit)
                {
                    rename(token, to: property.ascii)
                }
            }
            return .visitChildren
        }

        /// The Yiddish name of the model whose body declares `node` directly.
        private func enclosingModel(of node: InitializerDeclSyntax) -> Scalars? {
            guard let block = node.parent?.parent?.parent?.as(MemberBlockSyntax.self),
                let declaration = block.parent?.as(ClassDeclSyntax.self)
            else { return nil }
            let name = file.name(declaration.name)
            return table.models[name] == nil ? nil : name
        }

        // MARK: #Predicate

        override func visit(_ node: MacroExpansionExprSyntax) -> SyntaxVisitorContinueKind {
            guard words.english(node.macroName, in: file) == "Predicate" else { return .visitChildren }
            var root: Scalars?
            if let argument = node.genericArgumentClause?.arguments.first,
                case .type(let typeSyntax) = argument.argument, let type = typeSyntax.as(IdentifierTypeSyntax.self)
            {
                root = table.model(ofType: String(String.UnicodeScalarView(file.name(type.name))))
            }
            let closure = node.trailingClosure ?? node.arguments.lazy.compactMap { $0.expression.as(ClosureExprSyntax.self) }.first
            guard let closure else { return .visitChildren }
            var parameter: Scalars?
            switch closure.signature?.parameterClause {
            case .simpleInput(let list)?:
                parameter = list.first.map { file.name($0.name) }
            case .parameterClause(let clause)?:
                if let first = clause.parameters.first {
                    parameter = file.name(first.secondName ?? first.firstName)
                    if let type = first.type?.as(IdentifierTypeSyntax.self) {
                        root = table.model(ofType: String(String.UnicodeScalarView(file.name(type.name)))) ?? root
                    }
                }
            case nil:
                break
            }
            let resolver = Resolver(file: file, table: table, closure: closure, parameter: parameter, root: root)
            for token in closure.tokens(viewMode: .sourceAccurate) {
                guard token.keyPathInParent == \DeclReferenceExprSyntax.baseName,
                    let reference = token.parent?.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil,
                    reference.keyPathInParent == \MemberAccessExprSyntax.declName,
                    let access = reference.parent?.as(MemberAccessExprSyntax.self), let base = access.base,
                    let found = table.ascii(file.name(token), of: resolver.model(of: base))
                else { continue }
                rename(token, to: found.ascii)
            }
            return .visitChildren
        }

        /// The model an expression in a predicate's body has, as far as the text tells it.
        private struct Resolver {
            let file: ModeCRuleFile
            let table: Table
            let closure: ClosureExprSyntax
            let parameter: Scalars?
            let root: Scalars?

            func model(of expression: ExprSyntax) -> Scalars? {
                if let reference = expression.as(DeclReferenceExprSyntax.self) {
                    if case .dollarIdentifier("$0") = reference.baseName.tokenKind {
                        return innermostClosure(of: reference)?.id == closure.id ? root : nil
                    }
                    guard let parameter, file.name(reference.baseName) == parameter,
                        innermostClosure(of: reference)?.id == closure.id
                    else { return nil }
                    return root
                }
                if let access = expression.as(MemberAccessExprSyntax.self), let base = access.base,
                    let model = model(of: base), let property = table.properties[model]?[file.name(access.declName.baseName)]
                {
                    return table.model(ofType: property.type)
                }
                if let chained = expression.as(OptionalChainingExprSyntax.self) { return model(of: chained.expression) }
                if let forced = expression.as(ForceUnwrapExprSyntax.self) { return model(of: forced.expression) }
                return nil
            }

            private func innermostClosure(of node: some SyntaxProtocol) -> ClosureExprSyntax? {
                var current = node.parent
                while let parent = current {
                    if let found = parent.as(ClosureExprSyntax.self) { return found }
                    current = parent.parent
                }
                return nil
            }
        }

        // MARK: Key paths SwiftData reads

        override func visit(_ node: KeyPathExprSyntax) -> SyntaxVisitorContinueKind {
            guard readBySwiftData(node) else { return .visitChildren }
            var model: Scalars?
            var known = false
            if let root = node.root?.as(IdentifierTypeSyntax.self) {
                model = table.model(ofType: String(String.UnicodeScalarView(file.name(root.name))))
                known = model != nil
                // A key path rooted at a type that is no model names that type's members.
                if !known { return .visitChildren }
                // The root is a type position like any other here (outside SwiftData it stays
                // Yiddish: the key path is the forwarder's there).
                if let model, let ascii = table.models[model] { rename(root.name, to: ascii) }
            }
            for component in node.components {
                if component.component.is(KeyPathOptionalComponentSyntax.self) { continue }
                guard let property = component.component.as(KeyPathPropertyComponentSyntax.self),
                    property.declName.argumentNames == nil, property.genericArgumentClause == nil
                else { break }
                let name = file.name(property.declName.baseName)
                guard let found = table.ascii(name, of: known ? model : nil) else { break }
                rename(property.declName.baseName, to: found.ascii)
                model = found.type.flatMap(table.model(ofType:))
                known = model != nil
                if !known { break }
            }
            return .visitChildren
        }

        /// Whether the nearest call, attribute or macro around the key path (through labels and
        /// array literals only) is `SortDescriptor`, `FetchDescriptor`, `Query`, `Relationship`,
        /// `Index` or `Unique`.
        private func readBySwiftData(_ node: KeyPathExprSyntax) -> Bool {
            let readers: Set<String> = ["SortDescriptor", "FetchDescriptor", "Query", "Relationship", "Index", "Unique"]
            var current = node.parent
            while let parent = current {
                if let call = parent.as(FunctionCallExprSyntax.self) {
                    var called = call.calledExpression
                    if let specialized = called.as(GenericSpecializationExprSyntax.self) { called = specialized.expression }
                    guard let reference = called.as(DeclReferenceExprSyntax.self) else { return false }
                    return readers.contains(words.english(reference.baseName, in: file))
                }
                if let attribute = parent.as(AttributeSyntax.self) {
                    return words.attribute(attribute, in: file).map(readers.contains) ?? false
                }
                if let macro = parent.as(MacroExpansionExprSyntax.self) {
                    return readers.contains(words.english(macro.macroName, in: file))
                }
                guard parent.is(LabeledExprSyntax.self) || parent.is(LabeledExprListSyntax.self)
                    || parent.is(ArrayElementSyntax.self) || parent.is(ArrayElementListSyntax.self) || parent.is(ArrayExprSyntax.self)
                else { return false }
                current = parent.parent
            }
            return false
        }
    }
}

extension ModeCRuleFile {
    /// The index of the lexer token whose output holds the last byte of `token` (any kind of
    /// token, not only a word): the token B→C inserts after.
    func tokenIndex(endingAt token: TokenSyntax) -> Int? {
        let end = token.endPositionBeforeTrailingTrivia.utf8Offset
        guard end > 0 else { return nil }
        return tokens.lastIndex { $0.kind != .marker && $0.outputUTF8Range.contains(end - 1) }
    }
}
