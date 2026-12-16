// Internal: B→C's rule for the argument labels of a name that stands in English in Mode B
// (docs/b-to-c.md §4.18; task 0204; D-0159). The lexicon has no word for such a name, so the
// library has no wrapper for the member; English→Yiddish still translates its labels, and
// `xs.drop(בשעת:)` names nothing. Where the text and the target's facts show no declaration of the
// program with that name and those labels, the labels are written in English, as fallbacks of
// class `untranslated`. swift-syntax types never appear in the public API.

import SwiftSyntax

/// The English reading of a Yiddish argument label, as B→A reads a name (docs/a-to-b.md §6.2
/// steps 1 and 2) with dictionaries 2 and 5 and the lexicon, and without a project dictionary:
/// the one English label the dictionaries give the word, else its words. Nothing where that
/// reading is not certain (a Yiddish word with no entry, or a word with several).
struct LabelReadings: Sendable {
    typealias Scalars = [Unicode.Scalar]

    /// A Yiddish label of a dictionary entry → the distinct English labels in its place.
    private let entries: [Scalars: [String]]
    private let words: ABWords

    init(_ dictionaries: ABDictionaries) {
        let spelling = ABSpelling(spellings: dictionaries.spellings, keywords: dictionaries.keywords)
        let index = ABEntryIndex(dictionaries, respellings: [spelling.formatted, spelling.official])
        var entries: [Scalars: [String]] = [:]
        for entry in index.declarations {
            guard let yiddish = entry.yiddish.argumentLabels, let english = entry.english.argumentLabels,
                yiddish.count == english.count
            else { continue }
            for (label, reading) in zip(yiddish, english) {
                let key = Array(label.unicodeScalars)
                if entries[key]?.contains(reading) != true { entries[key, default: []].append(reading) }
            }
        }
        self.entries = entries
        words = ABWords(lexicon: dictionaries.lexicon, spelling: spelling)
    }

    /// The English of the bare label `yiddish` (no backticks), or nil.
    func english(_ yiddish: String) -> String? {
        if let found = entries[Array(yiddish.unicodeScalars)], found.count == 1 { return found[0] }
        let conversion = words.toEnglish(yiddish)
        // A word A→B left in English inside the label (`uniquing־שליסלען־מיט`) stays as it is.
        let certain = conversion.issues.allSatisfy { issue in
            if case .untranslated(let word) = issue { return word.unicodeScalars.allSatisfy(\.isASCII) }
            return false
        }
        return certain ? conversion.text : nil
    }
}

/// The modules the library knows (task 0211; D-0161 item 1): the wrapper modules of dictionary 2
/// (the groups of `bibliotek/config.yaml`), by their Yiddish name, their compiled name and their
/// English name, and the umbrella module. Any other module (another module of the project, a
/// third party's, an Apple module the library does not wrap such as `Darwin` or `CoreFoundation`
/// imported on its own) may extend a library type with a member that the label rule would take
/// for the library's.
struct KnownModules {
    typealias Scalars = [Unicode.Scalar]
    private let names: Set<Scalars>

    init(_ manifest: BibliotekManifest) {
        var names = Set<Scalars>()
        for module in manifest.modules {
            for name in [module.yiddish, module.compiled, module.english] { names.insert(Array(name.unicodeScalars)) }
        }
        names.insert(Array(manifest.umbrella.unicodeScalars))
        names.insert(Array(ModuleName.compiled(manifest.umbrella).unicodeScalars))
        self.names = names
    }

    /// True if `module` (as written in Mode B, or its compiled form) is a module the library knows.
    func contains(_ module: Scalars) -> Bool {
        names.contains(module) || names.contains(Array(ModuleName.compiled(String(String.UnicodeScalarView(module))).unicodeScalars))
    }

    /// The module an `import` names, as written in Mode B: the first component of its path, also
    /// for `@testable import M`, `import struct M.X` and `import M.Sub`.
    static func module(of node: ImportDeclSyntax, in file: ModeCRuleFile) -> Scalars? {
        guard let first = node.path.first else { return nil }
        let bare = Array(DecoratedName(String(String.UnicodeScalarView(file.name(first.name)))).bare.unicodeScalars)
        return bare.isEmpty ? nil : bare
    }

    /// The modules the file imports, anywhere in it (also inside every clause of `#if`).
    static func imports(in file: ModeCRuleFile) -> Set<Scalars> {
        final class Imports: SyntaxVisitor {
            let file: ModeCRuleFile
            var found = Set<Scalars>()
            init(file: ModeCRuleFile) {
                self.file = file
                super.init(viewMode: .sourceAccurate)
            }
            override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
                if let module = KnownModules.module(of: node, in: file) { found.insert(module) }
                return .skipChildren
            }
        }
        let visitor = Imports(file: file)
        visitor.walk(file.tree)
        return visitor.found
    }
}

enum UnwrappedLabelRules {
    typealias Scalars = [Unicode.Scalar]

    static let fallbackClass = FallbackClass.untranslated.rawValue

    static func plan(file: ModeCRuleFile, dictionaries: ModeCDictionaries) -> ModeCPlan {
        guard let readings = dictionaries.labelReadings else { return ModeCPlan() }
        // D-0161 item 2: without the target's facts the own members of the other files are unknown.
        guard dictionaries.hasTargetFacts else { return ModeCPlan() }
        let facts = dictionaries.targetFacts
        // D-0161 item 1: a module the library does not know, imported by any file of the target
        // (the facts) or by this one, may extend a library type with a member of that name.
        guard facts.unknownImports.isEmpty else { return ModeCPlan() }
        if let manifest = dictionaries.bibliotek {
            let known = KnownModules(manifest)
            guard KnownModules.imports(in: file).allSatisfy(known.contains) else { return ModeCPlan() }
        } else if !KnownModules.imports(in: file).isEmpty {
            return ModeCPlan()
        }
        let own = OwnSignatures(file: file)
        own.walk(file.tree)
        var memberSignatures: [Scalars: [[Scalars]]] = [:]
        for member in facts.ownMembers where member.kind == "func" {
            if let (base, labels) = signature(member.signature) { memberSignatures[base, default: []].append(labels) }
        }
        let visitor = Visitor(
            file: file, readings: readings, own: own, memberSignatures: memberSignatures,
            targetCases: Set(facts.ownCases.map { Array($0.unicodeScalars) }),
            wrapped: Set((dictionaries.bibliotek?.entries ?? []).map { Array($0.yiddish.baseName.unicodeScalars) }),
            task: dictionaries.bibliotek?.fallbackTasks[.untranslated] ?? "")
        visitor.walk(file.tree)
        return visitor.plan
    }

    /// `name(a:_:)` of the facts' `own-member` lines as the base name and the labels.
    static func signature(_ text: String) -> (base: Scalars, labels: [Scalars])? {
        let scalars = Array(text.unicodeScalars)
        guard let open = scalars.firstIndex(of: "("), scalars.last == ")" else { return nil }
        let labels = scalars[(open + 1)..<(scalars.count - 1)].split(separator: ":").map(Array.init)
        return (Array(scalars[..<open]), labels)
    }

    /// True if a call with the labels `used` (`_` for an argument without one; the positions in
    /// `trailing` are trailing closures without a label, which match any parameter) can be a call
    /// of a declaration with the labels `declared`: the same labels in order, parameters left
    /// out (they may have defaults), and further unlabelled arguments after an argument for a
    /// parameter, labelled or not (it may be variadic: `zzq(items: 1, 2, 3)`; task 0211, D-0161
    /// item 3).
    static func canCall(_ used: [Scalars], trailing: Set<Int>, _ declared: [Scalars]) -> Bool {
        var next = 0
        var variadic = false
        for (position, label) in used.enumerated() {
            let isTrailing = trailing.contains(position)
            if variadic, !isTrailing, label == ["_"] { continue }
            while next < declared.count, !isTrailing, declared[next] != label { next += 1 }
            guard next < declared.count else { return false }
            variadic = !isTrailing
            next += 1
        }
        return true
    }

    /// The functions and the enum cases with a payload that the file declares, at any depth, by
    /// base name, each with its labels (`_` for a parameter without one).
    private final class OwnSignatures: SyntaxVisitor {
        let file: ModeCRuleFile
        var signatures: [Scalars: [[Scalars]]] = [:]

        init(file: ModeCRuleFile) {
            self.file = file
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
            let labels = node.signature.parameterClause.parameters.map { parameter in
                parameter.firstName.tokenKind == .wildcard ? ["_"] : file.name(parameter.firstName)
            }
            signatures[file.name(node.name), default: []].append(labels)
            return .visitChildren
        }

        override func visit(_ node: EnumCaseElementSyntax) -> SyntaxVisitorContinueKind {
            if let clause = node.parameterClause {
                let labels = clause.parameters.map { parameter -> Scalars in
                    guard let first = parameter.firstName, first.tokenKind != .wildcard else { return ["_"] }
                    return file.name(first)
                }
                signatures[file.name(node.name), default: []].append(labels)
            }
            return .visitChildren
        }
    }

    private final class Visitor: SyntaxVisitor {
        let file: ModeCRuleFile
        let readings: LabelReadings
        let own: OwnSignatures
        /// The `func` members of every file of the target (`ownMembers`), by base name.
        let memberSignatures: [Scalars: [[Scalars]]]
        let targetCases: Set<Scalars>
        /// The Yiddish base names of dictionary 2: such a name has a wrapper.
        let wrapped: Set<Scalars>
        let task: String
        var plan = ModeCPlan()

        init(
            file: ModeCRuleFile, readings: LabelReadings, own: OwnSignatures, memberSignatures: [Scalars: [[Scalars]]],
            targetCases: Set<Scalars>, wrapped: Set<Scalars>, task: String
        ) {
            self.file = file
            self.readings = readings
            self.own = own
            self.memberSignatures = memberSignatures
            self.targetCases = targetCases
            self.wrapped = wrapped
            self.task = task
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            var labels: [TokenSyntax?] = node.arguments.map(\.label)
            var trailing: Set<Int> = []
            if node.trailingClosure != nil {
                trailing.insert(labels.count)
                labels.append(nil)
            }
            for closure in node.additionalTrailingClosures { labels.append(closure.label) }
            guard labels.contains(where: { $0 != nil }) else { return .visitChildren }
            var callee = node.calledExpression
            if let specialization = callee.as(GenericSpecializationExprSyntax.self) { callee = specialization.expression }
            // Only a member: `x.f(…)`, `.f(…)`. A bare `f(…)` or `T(…)` is left as written.
            if let member = callee.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil {
                restore(labels, of: member.declName.baseName, trailing: trailing)
            }
            return .visitChildren
        }

        /// A compound name of a member: `x.f(a:b:)`, `.f(a:)`.
        override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
            if let names = node.declName.argumentNames {
                let labels: [TokenSyntax?] = names.arguments.map { $0.name.tokenKind == .wildcard ? nil : $0.name }
                restore(labels, of: node.declName.baseName, trailing: nil)
            }
            return .visitChildren
        }

        /// Writes the labels of a call (`trailing`: its unlabelled trailing closures) or of a
        /// compound name (`trailing` nil) of the member `base` in English, unless the name is not
        /// English in Mode B or the program can mean a declaration of its own.
        private func restore(_ labels: [TokenSyntax?], of base: TokenSyntax, trailing: Set<Int>?) {
            guard let baseIndex = file.index(of: base) else { return }
            let name = file.tokens[baseIndex].text
            let plain = DecoratedName(name).bare.unicodeScalars
            guard plain.allSatisfy(\.isASCII), plain.contains(where: HebrewText.isASCIILetter) else { return }
            let used = labels.map { $0.map(file.name) ?? ["_"] }
            if standsBack(Array(name.unicodeScalars), used: used, trailing: trailing) { return }
            for case let label? in labels {
                guard let index = file.index(of: label) else { continue }
                let token = file.tokens[index]
                // A keyword's word is a name here; its English is the lexer's (as B→A writes it).
                if token.keywordSpelling != nil {
                    plan.rewrite(index, to: token.output, in: file, fallbackClass: fallbackClass, task: task)
                    continue
                }
                let decorated = DecoratedName(token.text)
                guard !decorated.bare.isEmpty, !decorated.bare.unicodeScalars.allSatisfy(\.isASCII),
                    let english = readings.english(decorated.bare)
                else { continue }
                plan.rewrite(index, to: decorated.written(english), in: file, fallbackClass: fallbackClass, task: task)
            }
        }

        private func standsBack(_ name: Scalars, used: [Scalars], trailing: Set<Int>?) -> Bool {
            // Dictionary 2 has the name: the member has a wrapper. `x.T(…)`: a type of the file.
            if wrapped.contains(name) || file.declaredTypes.contains(name) { return true }
            let inFile = own.signatures[name]
            let members = memberSignatures[name]
            for declared in (inFile ?? []) + (members ?? []) {
                if let trailing {
                    if canCall(used, trailing: trailing, declared) { return true }
                } else if declared == used {
                    return true
                }
            }
            // An enum case or a static member of another file: the facts have its name only. Not
            // when a function of that name explains the entry.
            return inFile == nil && members == nil && targetCases.contains(name)
        }
    }
}
