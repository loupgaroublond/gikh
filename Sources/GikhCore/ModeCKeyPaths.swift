// Internal: B→C's rule for key-path literals (docs/b-to-c.md §4.17; task 0156; D-0127). A key path
// cannot be inlined, so `\.אױסגאַנג` in Mode C would be the key path of the wrapper's computed
// property: unequal to the original's, without a stored-property offset or a KVC string. Where the
// text alone tells the original, a property component is written with the original's name, as a
// fallback of class `key-path`. swift-syntax types never appear in the public API.

import SwiftSyntax

enum KeyPathRules {
    typealias Scalars = [Unicode.Scalar]

    static func plan(file: ModeCRuleFile, dictionaries: ModeCDictionaries) -> ModeCPlan {
        guard let tables = Tables(dictionaries) else { return ModeCPlan() }
        let own = OwnDeclarations(file: file)
        own.walk(file.tree)
        // The program's own declarations: the file's, and those of the other files of the target
        // through the facts (none under `--no-target-facts`).
        let targetNames = dictionaries.targetFacts.declaredNameSet
        own.names = file.declared.union(targetNames)
        own.typeNames = file.declaredTypes.union(targetNames)
        // What only the facts tell: the tuple labels and the extension properties of the other files.
        own.tupleLabels.formUnion(dictionaries.targetFacts.tupleLabelSet)
        own.extensionMembers.formUnion(dictionaries.targetFacts.extensionPropertySet)
        let visitor = Visitor(file: file, tables: tables, own: own)
        visitor.walk(file.tree)
        return visitor.plan
    }

    /// What dictionaries 2 and 5 say about key-path components.
    struct Tables {
        /// A `key-path-roots:` entry: the labels of a method (nil for an attribute) and the root.
        struct Root {
            var labels: [Scalars]?
            var type: String
        }

        /// R2: the Yiddish base name of a dictionary-2 `var` → the English base names it has.
        var english: [Scalars: Set<String>] = [:]
        /// R1: the namespace of a type (`SwiftUI.EnvironmentValues`) → the Yiddish base name of
        /// a `var` of exactly that type → its English base name.
        var members: [String: [Scalars: String]] = [:]
        /// The Yiddish name of a dictionary-2 type → the namespaces of the types so named.
        var types: [Scalars: Set<String>] = [:]
        /// Dictionary 5's `key-path-roots:`, by the Yiddish base name of the attribute or method.
        var roots: [Scalars: [Root]] = [:]
        /// Dictionary 5's `tuple-labels:` (§4.16), also those the tuple-label rule leaves alone.
        var tupleLabels: Set<Scalars> = []
        /// The task of the class `key-path`; empty when the manifest names none.
        var task = ""

        /// Nil when there is nothing to write: no manifest, or no `var` in it.
        init?(_ dictionaries: ModeCDictionaries) {
            guard let manifest = dictionaries.bibliotek else { return nil }
            task = manifest.fallbackTasks[.keyPath] ?? ""
            for entry in manifest.entries where entry.yiddish.argumentLabels == nil {
                let yiddish = Array(entry.yiddish.baseName.unicodeScalars)
                switch entry.kind {
                case .variable:
                    english[yiddish, default: []].insert(entry.english.baseName)
                    members[entry.namespace.path, default: [:]][yiddish] = entry.english.baseName
                case .type:
                    types[yiddish, default: []].insert(entry.namespace.path + "." + entry.english.baseName)
                default: break
                }
            }
            guard !english.isEmpty else { return nil }
            let prefix = MacroSelectorDictionary.keyPathRootPrefix
            for entry in dictionaries.macros {
                let namespace = entry.entry.namespace
                if namespace == MacroSelectorDictionary.tupleLabelNamespace {
                    tupleLabels.insert(Array(entry.entry.yiddish.baseName.unicodeScalars))
                } else if namespace.path.hasPrefix(prefix) {
                    roots[Array(entry.entry.yiddish.baseName.unicodeScalars), default: []].append(
                        Root(
                            labels: entry.entry.yiddish.argumentLabels?.map { Array($0.unicodeScalars) },
                            type: String(namespace.path.dropFirst(prefix.count))))
                }
            }
        }
    }

    /// What makes the rule stand back.
    private final class OwnDeclarations: SyntaxVisitor {
        let file: ModeCRuleFile
        /// Every name the file or the target declares (R2 stands back for it).
        var names: Set<Scalars> = []
        /// The file's types and every name the target declares (no root is read from such a name).
        var typeNames: Set<Scalars> = []
        /// The labels of the tuple types and tuple literals of the file and, through the facts,
        /// of the other files of the target (R2 stands back for them: no rule renames a label).
        var tupleLabels: Set<Scalars> = []
        /// The properties the file, and through the facts the target, declares in extensions,
        /// also under `#if` (`OwnNames.extensionProperties`): such a member of a library type wins
        /// over the wrapper of the same name, so the original's name would mean another member
        /// (R1 stands back for it).
        var extensionMembers: Set<Scalars> = []

        init(file: ModeCRuleFile) {
            self.file = file
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            extensionMembers.formUnion(OwnNames.extensionProperties(of: node, in: file))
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
    }

    private final class Visitor: SyntaxVisitor {
        let file: ModeCRuleFile
        let tables: Tables
        let own: OwnDeclarations
        var plan = ModeCPlan()

        init(file: ModeCRuleFile, tables: Tables, own: OwnDeclarations) {
            self.file = file
            self.tables = tables
            self.own = own
            super.init(viewMode: .sourceAccurate)
        }

        /// The namespace of the root type of `node`, when the text alone tells it (R1).
        private func knownRoot(_ node: KeyPathExprSyntax) -> String? {
            // (a) The root is written: a plain name that is exactly one dictionary-2 type and that
            // no file of the target declares.
            if let root = node.root {
                guard let type = root.as(IdentifierTypeSyntax.self), let name = file.scalars(type.name),
                    !own.typeNames.contains(name), let found = tables.types[name], found.count == 1
                else { return nil }
                return found.first
            }
            // (b) No root: the first argument, unlabelled, of an attribute or a method call that
            // dictionary 5's `key-path-roots:` lists and the target does not declare.
            guard let argument = node.parent?.as(LabeledExprSyntax.self), argument.label == nil,
                let list = argument.parent?.as(LabeledExprListSyntax.self), list.first?.id == argument.id
            else { return nil }
            if let attribute = list.parent?.as(AttributeSyntax.self) {
                guard let type = attribute.attributeName.as(IdentifierTypeSyntax.self),
                    type.genericArgumentClause == nil, let name = file.scalars(type.name),
                    !own.typeNames.contains(name)
                else { return nil }
                return tables.roots[name]?.first { $0.labels == nil }?.type
            }
            if let call = list.parent?.as(FunctionCallExprSyntax.self), call.trailingClosure == nil,
                let member = call.calledExpression.as(MemberAccessExprSyntax.self),
                member.declName.argumentNames == nil, let name = file.scalars(member.declName.baseName),
                !own.names.contains(name)
            {
                let labels = list.map { $0.label.map(file.name) ?? ["_"] }
                return tables.roots[name]?.first { $0.labels == labels }?.type
            }
            return nil
        }

        override func visit(_ node: KeyPathExprSyntax) -> SyntaxVisitorContinueKind {
            let root = knownRoot(node)
            for (position, component) in node.components.enumerated() {
                // Only a property: no subscript, no optional chaining mark, no method, no `self`.
                guard let property = component.component.as(KeyPathPropertyComponentSyntax.self),
                    property.declName.argumentNames == nil, property.genericArgumentClause == nil,
                    let index = file.index(of: property.declName.baseName), let name = file.scalars(property.declName.baseName)
                else { continue }
                var english: String?
                // R1: the first component of a known root that has the member itself.
                if position == 0, let root, !own.extensionMembers.contains(name) {
                    english = tables.members[root]?[name]
                }
                // R2: nothing the program declares has the name, and the name has one original.
                if english == nil, !own.names.contains(name), !own.tupleLabels.contains(name),
                    !tables.tupleLabels.contains(name), let found = tables.english[name], found.count == 1
                {
                    english = found.first
                }
                if let english {
                    plan.rewrite(index, to: english, in: file, fallbackClass: FallbackClass.keyPath.rawValue, task: tables.task)
                } else if let found = tables.english[name] {
                    // §4.17a: it stays Yiddish and may be the wrapper's property: reported.
                    let reason =
                        found.count > 1
                        ? "several-originals"
                        : own.tupleLabels.contains(name) || tables.tupleLabels.contains(name) ? "tuple-label" : "own-name"
                    plan.keyPathWrappers[index] = (reason, found.sorted { $0.unicodeScalars.lexicographicallyPrecedes($1.unicodeScalars) })
                }
            }
            return .visitChildren
        }
    }
}

/// What a file declares that the key-path rule (§4.17) and the tuple-label rule (§4.16) stand back
/// for, read the same way for the file itself and, in the prepass, for the target's facts (§4.9a).
enum OwnNames {
    typealias Scalars = [Unicode.Scalar]

    /// The properties declared directly in the body of `node`: each identifier binding of a
    /// `var`/`let` that is a member of the extension, also inside `#if` blocks at any depth
    /// (task 0193; D-0135 choice 4 as amended). Not the members of nested types, not locals.
    /// B→C does not evaluate compilation conditions: a member counts in every clause, also one
    /// that is not compiled (there the wrapper's key path is written; it reads the same value).
    static func extensionProperties(of node: ExtensionDeclSyntax, in file: ModeCRuleFile) -> Set<Scalars> {
        var found: Set<Scalars> = []
        func collect(_ members: MemberBlockItemListSyntax) {
            for member in members {
                if let variable = member.decl.as(VariableDeclSyntax.self) {
                    for binding in variable.bindings {
                        if let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier {
                            found.insert(file.name(name))
                        }
                    }
                } else if let ifConfig = member.decl.as(IfConfigDeclSyntax.self) {
                    for clause in ifConfig.clauses {
                        if case .decls(let members)? = clause.elements { collect(members) }
                    }
                }
            }
        }
        collect(node.memberBlock.members)
        return found
    }

    /// The label a tuple type's element declares (`(צאָל: ״גאַנץ)`); none for `_` and for a
    /// parameter of a function type, whose first name is no label.
    static func label(of node: TupleTypeElementSyntax, in file: ModeCRuleFile) -> Scalars? {
        guard let name = node.firstName, name.tokenKind != .wildcard,
            node.parent?.keyPathInParent != \FunctionTypeSyntax.parameters
        else { return nil }
        return file.name(name)
    }

    /// The labels of a tuple literal.
    static func labels(of node: TupleExprSyntax, in file: ModeCRuleFile) -> [Scalars] {
        node.elements.compactMap { $0.label.map(file.name) }
    }
}
