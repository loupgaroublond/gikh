// Task 0227: Yiddish declarations of five SDK macros in ביבליאָטעק (BG §7.5; docs/w11-plan.md §1.3, S1, S2).

/// The macros the generator declares under a Yiddish name: a declaration that names Apple's own
/// implementation (`#externalMacro(module:type:)`) expands to the same code as the English one (S1),
/// so Mode C may keep the Yiddish name. Every other macro (`Attribute`, `Relationship`,
/// `Transient`, …) is declared nowhere: SwiftData reads those by name (S3).
public enum BibliotekMacros {

    /// English macro name → the implementation its SDK declaration names. A macro of the interface
    /// is declared only when both its name and its `#externalMacro` are those of this table.
    public static let implementations: [String: (module: String, type: String)] = [
        "State": ("SwiftUIMacros", "StateMacro"),
        "Observable": ("ObservationMacros", "ObservableMacro"),
        "Model": ("SwiftDataMacros", "PersistentModelMacro"),
        "Query": ("SwiftDataMacros", "QueryMacro"),
        "Predicate": ("FoundationMacros", "PredicateMacro"),
    ]

    /// True if a ביבליאָטעק source may hold a macro whose definition is `#externalMacro(module:
    /// type:)` with these strings (the form check, BG §11).
    static func isDeclarable(module: String?, type: String?) -> Bool {
        implementations.values.contains { $0.module == module && $0.type == type }
    }
}

enum BibliotekMacroGenerating {

    /// One declaration to write: the group whose file holds it and its text.
    struct Block {
        var interfaceIndex: Int
        var text: String
    }

    /// BG §7.5. For each selected symbol `{namespace: G, english: N}` (no labels) with `N` one of
    /// the five, every macro named `N` of the group `G` that is neither deprecated nor unavailable
    /// and names the implementation of the table: declared with the Yiddish name of `N`. A macro
    /// with argument labels is declared only when dictionary 2 has an initializer of the type
    /// `G.N` with the same English labels: its Yiddish labels are the initializer's (the expansion
    /// calls `.init(<labels>: …)`, S2). In interface order, then source order.
    static func blocks(
        _ prepared: BibliotekGenerating.Prepared, selection: [SelectedSymbol], entries: [ManifestEntry],
        translator: BibliotekTranslator
    ) -> [Block] {
        var yiddishNames: [String: String] = [:]
        var order: [String] = []
        for symbol in selection where symbol.english.argumentLabels == nil {
            let name = symbol.english.baseName
            guard BibliotekMacros.implementations[name] != nil else { continue }
            let key = symbol.namespace.path + " " + name
            guard yiddishNames[key] == nil else { continue }
            let r = translator.convert(name, senses: symbol.senses)
            guard r.missing.isEmpty, r.ambiguous.isEmpty, !translator.isOtherKeywordsWord(r.text, english: name)
            else { continue }
            yiddishNames[key] = r.text
            order.append(key)
        }
        guard !yiddishNames.isEmpty else { return [] }
        var initializers: [String: [ManifestEntry]] = [:]
        for entry in entries where entry.kind == .initializer {
            initializers[entry.namespace.path, default: []].append(entry)
        }
        var result: [Block] = []
        // The same macro read from two interfaces of a group (Foundation's Swift interface and its
        // Clang synthesis, which writes `Swift.Bool` for `Swift::Bool`) is declared once, the first.
        var seen: Set<String> = []
        for macro in prepared.macros {
            let key = macro.namespace.path + " " + macro.name
            guard let yiddish = yiddishNames[key], macro.skip == nil,
                let implementation = BibliotekMacros.implementations[macro.name],
                macro.externalModule == implementation.module, macro.externalType == implementation.type
            else { continue }
            let labels = macro.parameters.map(\.label)
            var yiddishLabels = labels
            if labels.contains(where: { $0 != "_" }) {
                let type = macro.namespace.path + "." + macro.name
                guard let initializer = (initializers[type] ?? []).first(where: { $0.english.argumentLabels == labels }),
                    let found = initializer.yiddish.argumentLabels, found.count == labels.count
                else { continue }
                yiddishLabels = found
            }
            let text = render(macro, yiddish: yiddish, labels: yiddishLabels)
            let group = prepared.config.groups.firstIndex { $0.modules.contains(macro.module) } ?? 0
            guard seen.insert("\(group) " + text.replacingOccurrences(of: "::", with: ".")).inserted else { continue }
            result.append(Block(interfaceIndex: macro.interfaceIndex, text: text))
        }
        return result
    }

    /// The SDK's declaration with the Yiddish name and labels: its attributes one per line, then
    /// `public macro <name><generics>(<parameters>) -> <result> = <definition> <where>`.
    static func render(_ macro: ReadMacro, yiddish: String, labels: [String]) -> String {
        var lines = macro.attributes
        var signature = "public macro \(yiddish)\(macro.genericClause ?? "")("
        signature += BibliotekEmitter.parameters(macro.parameters, yiddishLabels: labels) + ")"
        if let result = macro.result { signature += " -> " + result }
        if let module = macro.externalModule, let type = macro.externalType {
            signature += " = #externalMacro(module: \"\(module)\", type: \"\(type)\")"
        } else {
            signature += " = " + macro.definition
        }
        if let whereClause = macro.whereClause { signature += " " + whereClause }
        lines.append(signature)
        return lines.joined(separator: "\n")
    }
}
