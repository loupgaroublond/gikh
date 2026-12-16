// Internal: the generator's selection, translation and outcome (BG §5.1, §7.1, §8, §15) and the
// Swift it writes (BG §7.3, §7.4).

/// Converts English names to Yiddish with the lexicon only, recording the lookup keys.
struct BibliotekTranslator {
    let lexicon: Lexicon
    /// Every keyword's Yiddish word and variants → the English spellings of their keywords.
    let keywordWords: [String: Set<String>]

    init(lexicon: Lexicon) {
        self.lexicon = lexicon
        var words: [String: Set<String>] = [:]
        for entry in lexicon.entries where entry.keyword {
            guard let english = entry.english else { continue }
            for word in [entry.yiddish] + entry.variants {
                words[word, default: []].insert(english)
            }
        }
        keywordWords = words
    }

    struct Result {
        var text: String
        var keys: [String] = []
        var missing: [String] = []
        var ambiguous: [String] = []
        var unsupported = false
    }

    /// The conversion of one name, with `senses` as the lookup filter (BG §5.1).
    func convert(_ name: String, senses: [String: String] = [:]) -> Result {
        var keys: [String] = []
        var missing: [String] = []
        var ambiguous: [String] = []
        let conversion = NameConversionAlgorithm.toYiddish(name) { key in
            keys.append(key)
            var entries = lexicon.entries(english: key)
            if let sense = senses[key] { entries = entries.filter { $0.sense == sense } }
            if entries.isEmpty {
                if !missing.contains(key) { missing.append(key) }
            } else if entries.count > 1 {
                if !ambiguous.contains(key) { ambiguous.append(key) }
            }
            return entries
        }
        var result = Result(text: conversion.text, keys: keys, missing: missing, ambiguous: ambiguous)
        if conversion.issues.contains(.unsupportedName) {
            result.unsupported = true
            if !result.missing.contains(name) { result.missing.append(name) }
        }
        return result
    }

    /// True when `yiddish` is the word (or a variant) of a keyword whose English spelling is
    /// not `english`: Mode B would read the name as that keyword.
    func isOtherKeywordsWord(_ yiddish: String, english: String) -> Bool {
        guard let keywords = keywordWords[yiddish] else { return false }
        return !keywords.contains(english)
    }
}

/// One selected symbol's outcome.
struct BibliotekOutcome {
    var symbol: SelectedSymbol
    var entry: ManifestEntry?
    var unwrapped: UnwrappedSymbol?
    /// The declarations to emit (wrapped only), in input order.
    var declarations: [ReadDeclaration] = []
    /// Words for `--missing-words`: (key, ambiguous).
    var words: [(String, Bool)] = []
    /// D-0084 item 1: not selected; added because a call could confuse it with a selected overload.
    var added = false
}

enum BibliotekGenerating {

    struct Prepared {
        var config: BibliotekConfig
        var interfaces: [InterfaceText]
        var reads: [ReadInterface]
        var declarations: [ReadDeclaration]
        var types: [String: ReadType]
        /// Task 0227: every interface's public macros, in interface order.
        var macros: [ReadMacro] = []
    }

    static func typeKey(_ module: String, _ path: [String]) -> String { module + "::" + path.joined(separator: ".") }

    static func prepare(_ interfaces: [InterfaceText], config: BibliotekConfig) throws(BibliotekError) -> Prepared {
        var reads: [ReadInterface] = []
        var declarations: [ReadDeclaration] = []
        var types: [String: ReadType] = [:]
        var macros: [ReadMacro] = []
        for (index, interface) in interfaces.enumerated() {
            let read = try InterfaceReading.read(interface, config: config)
            reads.append(read)
            for var macro in read.macros {
                macro.interfaceIndex = index
                macros.append(macro)
            }
            for var declaration in read.declarations {
                declaration.interfaceIndex = index
                declarations.append(declaration)
            }
            for type in read.types where types[typeKey(type.module, type.path)] == nil {
                types[typeKey(type.module, type.path)] = type
            }
        }
        return Prepared(
            config: config, interfaces: interfaces, reads: reads, declarations: declarations, types: types, macros: macros)
    }

    /// The lookup keys of a symbol's name: the base (not `init` or `subscript`) and each label.
    static func lookupKeys(_ english: Signature, translator: BibliotekTranslator) -> [String] {
        var keys: [String] = []
        if english.baseName != "init", english.baseName != "subscript" {
            keys += translator.convert(english.baseName).keys
        }
        for label in english.argumentLabels ?? [] where label != "_" {
            keys += translator.convert(label).keys
        }
        return keys
    }

    /// BG §5.1: item by item, key by key in scalar order.
    static func checkSenses(_ selection: [SelectedSymbol], translator: BibliotekTranslator) throws(BibliotekError) {
        for symbol in selection where !symbol.senses.isEmpty {
            let keys = Set(lookupKeys(symbol.english, translator: translator))
            for word in symbol.senses.keys.sorted(by: BibliotekRules.scalarLess) {
                let sense = symbol.senses[word]!
                guard keys.contains(word) else { throw .senseForUnusedWord(symbol.location, word: word) }
                guard translator.lexicon.entries(english: word).contains(where: { $0.sense == sense }) else {
                    throw .unknownSense(symbol.location, word: word, sense: sense)
                }
            }
        }
    }

    /// The outcome of every selected symbol (BG §7.1), in selection order.
    static func outcomes(
        _ prepared: Prepared, selection: [SelectedSymbol], translator: BibliotekTranslator
    ) throws(BibliotekError) -> [BibliotekOutcome] {
        var byKey: [String: [Int]] = [:]
        for (index, declaration) in prepared.declarations.enumerated() {
            byKey[declaration.declaration.namespace.path + " " + declaration.declaration.english.text, default: []]
                .append(index)
        }
        var result: [BibliotekOutcome] = []
        for symbol in selection {
            let indices = byKey[symbol.namespace.path + " " + symbol.english.text] ?? []
            // Task 0227: a name only a macro of the five has (`Model`) selects that macro, nothing else.
            if indices.isEmpty, symbol.english.argumentLabels == nil,
                BibliotekMacros.implementations[symbol.english.baseName] != nil,
                prepared.macros.contains(where: {
                    $0.name == symbol.english.baseName && BibliotekRules.sameScalars($0.namespace.path, symbol.namespace.path)
                })
            {
                continue
            }
            guard !indices.isEmpty else {
                throw .selectedSymbolNotFound(namespace: symbol.namespace, english: symbol.english, location: symbol.location)
            }
            result.append(outcome(symbol, declarations: candidates(indices.map { prepared.declarations[$0] }), translator: translator))
        }
        return result
    }

    /// The declarations of one (namespace, signature) that are wrapped together (BG §7.1).
    static func candidates(_ all: [ReadDeclaration]) -> [ReadDeclaration] {
        var declarations = all
        if declarations.contains(where: { $0.declaration.contexts.contains(.requirement) && $0.declaration.kind != .type }) {
            declarations = declarations.filter { $0.declaration.contexts.contains(.requirement) }
        }
        var seen: Set<String> = []
        return declarations.filter { seen.insert($0.shapeKey).inserted }
    }

    static func outcome(
        _ symbol: SelectedSymbol, declarations: [ReadDeclaration], translator: BibliotekTranslator
    ) -> BibliotekOutcome {
        var outcome = BibliotekOutcome(symbol: symbol)
        func unwrapped(_ reason: UnwrappedReason, _ fallback: FallbackClass?, words: [String] = []) -> BibliotekOutcome {
            var o = outcome
            o.unwrapped = UnwrappedSymbol(
                namespace: symbol.namespace, english: symbol.english, reason: reason, fallback: fallback, words: words)
            return o
        }
        for reason in [UnwrappedReason.deprecated, .unavailable, .noRenameNeeded]
        where declarations.allSatisfy({ $0.declaration.skip == reason }) {
            return unwrapped(reason, nil)
        }
        let remaining = declarations.filter { $0.declaration.skip == nil }
        guard let first = remaining.first else {
            let reason = declarations[0].declaration.skip!
            return unwrapped(reason, fallbackClass(of: reason))
        }
        // Translation (BG §7.1 step 2).
        let english = symbol.english
        let kind = first.declaration.kind
        var missing: [String] = []
        var ambiguous: [String] = []
        var keywordWords: [String] = []
        func add(_ r: BibliotekTranslator.Result, english name: String) -> String {
            for key in r.missing where !missing.contains(key) { missing.append(key) }
            for key in r.ambiguous where !ambiguous.contains(key) { ambiguous.append(key) }
            if r.missing.isEmpty, r.ambiguous.isEmpty, translator.isOtherKeywordsWord(r.text, english: name) {
                keywordWords.append(name)
            }
            return r.text
        }
        let base: String
        switch english.baseName {
        case "init" where kind == .initializer: base = ""
        case "subscript" where kind == .subscript: base = "subscript"
        default: base = add(translator.convert(english.baseName, senses: symbol.senses), english: english.baseName)
        }
        var labels: [String]?
        if let englishLabels = english.argumentLabels {
            labels = englishLabels.map { label in
                if label == "_" { return "_" }
                if label == "wrappedValue", kind == .initializer, first.parentIsPropertyWrapper { return label }
                return add(translator.convert(label, senses: symbol.senses), english: label)
            }
        }
        if !missing.isEmpty {
            outcome.words = missing.map { ($0, false) } + ambiguous.map { ($0, true) }
            return withWords(unwrapped(.missingWords, .untranslated, words: missing), outcome.words)
        }
        if !ambiguous.isEmpty {
            outcome.words = ambiguous.map { ($0, true) }
            return withWords(unwrapped(.ambiguousWords, .untranslated, words: ambiguous), outcome.words)
        }
        if !keywordWords.isEmpty {
            return unwrapped(.keywordWord, .untranslated, words: keywordWords)
        }
        let yiddish = Signature(baseName: base, argumentLabels: labels)
        var contexts: Set<FallbackClass> = []
        for declaration in remaining { contexts.formUnion(declaration.declaration.contexts) }
        outcome.entry = ManifestEntry(
            namespace: symbol.namespace, english: english, yiddish: yiddish, kind: kind,
            generic: kind == .type ? (first.genericClause != nil && !first.isProtocol) : nil,
            fallback: FallbackClass.allCases.filter(contexts.contains),
            parents: kind == .type ? first.parents : [])
        outcome.declarations = kind == .type ? [first] : remaining
        return outcome
    }

    private static func withWords(_ o: BibliotekOutcome, _ words: [(String, Bool)]) -> BibliotekOutcome {
        var o = o
        o.words = words
        return o
    }

    static func fallbackClass(of reason: UnwrappedReason) -> FallbackClass? {
        switch reason {
        case .deprecated, .unavailable, .noRenameNeeded: return nil
        case .missingWords, .ambiguousWords, .keywordWord: return .untranslated
        case .variadic: return .variadic
        case .unsupportedFeature: return .unsupported
        }
    }

    /// The order of entries and declarations (BG §7.4).
    static func less(_ a: (Namespace, Signature), _ b: (Namespace, Signature)) -> Bool {
        if !BibliotekRules.sameScalars(a.0.path, b.0.path) { return BibliotekRules.scalarLess(a.0.path, b.0.path) }
        return BibliotekRules.scalarLess(a.1.text, b.1.text)
    }

    // MARK: Generation

    static func generate(
        interfaces: [InterfaceText], config: BibliotekConfig, selection: [SelectedSymbol], lexicon: Lexicon,
        sdkVersion: String, typeCorrections: [BibliotekTypeCorrection] = []
    ) throws(BibliotekError) -> BibliotekGeneration {
        let prepared = try prepare(interfaces, config: config)
        let translator = BibliotekTranslator(lexicon: lexicon)

        // Module names (BG §8.1).
        var modules: [WrapperModule] = []
        for group in config.groups {
            let r = translator.convert(group.english)
            guard r.missing.isEmpty, r.ambiguous.isEmpty else {
                throw .moduleNameUntranslatable(group: group.english, words: r.missing + r.ambiguous)
            }
            // D-0061 item 1: the lowest mode the group's interfaces state; 6 when none states one.
            let modes = prepared.reads.indices.filter { group.modules.contains(prepared.interfaces[$0].module) }
                .compactMap { prepared.reads[$0].languageMode }
            modules.append(WrapperModule(
                english: group.english, yiddish: r.text, compiled: BibliotekGenerator.compiledModuleName(ofTarget: r.text),
                reexports: group.reexports, languageMode: modes.min() ?? 6))
        }
        guard lexicon.containsWord(config.umbrella) else {
            throw .moduleNameUntranslatable(group: config.umbrella, words: [config.umbrella])
        }

        try checkSenses(selection, translator: translator)
        let familyResult = families(
            prepared, outcomes: try outcomes(prepared, selection: selection, translator: translator), translator: translator)
        let outcomes = familyResult.outcomes

        var wrapped = outcomes.filter { $0.entry != nil }
        wrapped.sort { less(($0.entry!.namespace, $0.entry!.english), ($1.entry!.namespace, $1.entry!.english)) }
        // D-0074 item 5: the compiler's types of Clang-synthesized declarations.
        var appliedCorrections: [BibliotekTypeCorrection] = []
        if !typeCorrections.isEmpty {
            for w in wrapped.indices {
                for i in wrapped[w].declarations.indices {
                    let input = interfaces[wrapped[w].declarations[i].interfaceIndex].source.file
                    if let applied = BibliotekTypeProbes.apply(typeCorrections, to: &wrapped[w].declarations[i], input: input) {
                        wrapped[w].declarations[i].typeCorrected = true
                        if !appliedCorrections.contains(applied) { appliedCorrections.append(applied) }
                    }
                }
            }
        }
        let entries = wrapped.map { $0.entry! }
        // An added overload that is withheld is not in `unwrapped`: it was not selected (D-0084 item 2).
        let unwrapped = outcomes.filter { !$0.added }.compactMap(\.unwrapped).sorted { less(($0.namespace, $0.english), ($1.namespace, $1.english)) }

        // Collisions (BG §7.1).
        let moduleEntries = modules.map {
            DictionaryEntry(
                dictionary: .bibliotek, namespace: BibliotekDictionary.moduleNamespace,
                english: Signature(baseName: $0.english, argumentLabels: nil),
                yiddish: Signature(baseName: $0.yiddish, argumentLabels: nil), location: nil)
        }
        let entryDictionary = entries.map {
            DictionaryEntry(dictionary: .bibliotek, namespace: $0.namespace, english: $0.english, yiddish: $0.yiddish, location: nil)
        }
        do {
            _ = try NameMap(entries: moduleEntries + entryDictionary)
        } catch {
            if case .duplicateYiddishName(let namespace, let first, let second) = error {
                throw .collision(namespace: namespace, yiddish: second.yiddish, first: first.english, second: second.english)
            }
            throw .nameMap(error)
        }

        // Fallback tasks (BG §4, §9.1).
        var used: Set<FallbackClass> = []
        for entry in entries { used.formUnion(entry.fallback) }
        for symbol in unwrapped { if let f = symbol.fallback { used.insert(f) } }
        // `key-path` is a class of B→C alone (D-0127 item 3): no entry carries it, so its task is
        // carried whenever the configuration names one, and the class is optional.
        if config.fallbackTasks[.keyPath] != nil { used.insert(.keyPath) }
        var fallbackTasks: [FallbackClass: String] = [:]
        for fallbackClass in FallbackClass.allCases where used.contains(fallbackClass) {
            guard let task = config.fallbackTasks[fallbackClass] else { throw .fallbackClassWithoutTask(fallbackClass) }
            fallbackTasks[fallbackClass] = task
        }

        var manifest = BibliotekManifest(
            sdkVersion: sdkVersion, inputs: interfaces.map(\.source.file), modules: modules, umbrella: config.umbrella,
            fallbackTasks: fallbackTasks, entries: entries, unwrapped: unwrapped, typeCorrections: appliedCorrections)
        manifest.unwrappedOverloads = familyResult.unwrappedOverloads
        manifest.incompleteFamilies = familyResult.gaps
        // D-0122 items 1 and 2: one row per affected original that is wrapped, in the order of the
        // entries; the same declaration read from two interfaces is one row.
        var anchorShapes: Set<String> = []
        for outcome in wrapped {
            guard let entry = outcome.entry, entry.kind == .function else { continue }
            for declaration in outcome.declarations where declaration.needsAnchor {
                let module = prepared.interfaces[declaration.interfaceIndex].module
                let group = config.groups.first { $0.modules.contains(module) } ?? config.groups[0]
                guard anchorShapes.insert(BibliotekEmitter.anchor(declaration, name: "_").joined(separator: "\n")).inserted
                else { continue }
                manifest.anchors.append(BibliotekAnchor(
                    group: group.english, namespace: entry.namespace, english: entry.english,
                    declaration: BibliotekEmitter.anchor(declaration, name: "\(BibliotekAnchor.namePrefix)\(manifest.anchors.count)")))
            }
        }
        let macroBlocks = BibliotekMacroGenerating.blocks(
            prepared, selection: selection, entries: entries, translator: translator)
        let files = BibliotekEmitter.files(prepared, modules: modules, wrapped: wrapped, macros: macroBlocks)
        return BibliotekGeneration(files: files, manifest: manifest)
    }

    /// D-0074 item 5: one probe per wrapped declaration of a Clang synthesis whose type text has
    /// `Swift.Double`, in the order of the wrapped entries (BG §7.4), then of their declarations.
    static func typeProbes(
        interfaces: [InterfaceText], config: BibliotekConfig, selection: [SelectedSymbol], lexicon: Lexicon
    ) throws(BibliotekError) -> [BibliotekTypeProbe] {
        let prepared = try prepare(interfaces, config: config)
        let translator = BibliotekTranslator(lexicon: lexicon)
        try checkSenses(selection, translator: translator)
        var wrapped = families(
            prepared, outcomes: try outcomes(prepared, selection: selection, translator: translator), translator: translator
        ).outcomes.filter { $0.entry != nil }
        wrapped.sort { less(($0.entry!.namespace, $0.entry!.english), ($1.entry!.namespace, $1.entry!.english)) }
        var probes: [BibliotekTypeProbe] = []
        for outcome in wrapped {
            for d in outcome.declarations {
                if let probe = BibliotekTypeProbes.probe(d, input: interfaces[d.interfaceIndex].source.file, types: prepared.types),
                    !probes.contains(probe)
                {
                    probes.append(probe)
                }
            }
        }
        return probes
    }

    static func missingWords(
        interfaces: [InterfaceText], config: BibliotekConfig, selection: [SelectedSymbol], lexicon: Lexicon
    ) throws(BibliotekError) -> [BibliotekMissingWord] {
        let prepared = try prepare(interfaces, config: config)
        let translator = BibliotekTranslator(lexicon: lexicon)
        var result: [BibliotekMissingWord] = []
        var index: [String: Int] = [:]
        func add(_ key: String, ambiguous: Bool, usedBy: String) {
            if let i = index[key] {
                if !result[i].usedBy.contains(usedBy) { result[i].usedBy.append(usedBy) }
                return
            }
            index[key] = result.count
            let senses = ambiguous ? lexicon.entries(english: key).map { $0.sense ?? "" } : []
            result.append(BibliotekMissingWord(english: key, ambiguous: ambiguous, usedBy: [usedBy], senses: senses))
        }
        for group in config.groups {
            let r = translator.convert(group.english)
            for key in r.missing { add(key, ambiguous: false, usedBy: "module \(group.english)") }
            for key in r.ambiguous { add(key, ambiguous: true, usedBy: "module \(group.english)") }
        }
        if !lexicon.containsWord(config.umbrella) {
            add(config.umbrella, ambiguous: false, usedBy: "module \(config.umbrella)")
        }
        try checkSenses(selection, translator: translator)
        let selected = try outcomes(prepared, selection: selection, translator: translator)
        for outcome in families(prepared, outcomes: selected, translator: translator).outcomes {
            for (key, ambiguous) in outcome.words {
                add(key, ambiguous: ambiguous, usedBy: "\(outcome.symbol.namespace.path) \(outcome.symbol.english.text)")
            }
        }
        return result
    }
}

// MARK: - The Swift text

enum BibliotekEmitter {

    static let header = "// GENERATED by `gikh bridge --generate`. Do not edit.\n"

    static func files(
        _ prepared: BibliotekGenerating.Prepared, modules: [WrapperModule], wrapped: [BibliotekOutcome],
        macros: [BibliotekMacroGenerating.Block] = []
    ) -> [GeneratedFile] {
        let config = prepared.config
        var blocks: [[String]] = Array(repeating: [], count: config.groups.count)
        func groupIndex(ofInterface index: Int) -> Int {
            let module = prepared.interfaces[index].module
            return config.groups.firstIndex { $0.modules.contains(module) } ?? 0
        }
        // Task 0157: a protocol's own associated types (not underscored), in interface order.
        var associated: [String: [String]] = [:]
        for d in prepared.declarations where d.isAssociatedType && d.declaration.contexts == [.requirement] {
            let key = BibliotekGenerating.typeKey(d.declaringModule, d.typePath)
            let name = d.declaration.english.baseName
            if !(associated[key] ?? []).contains(name) { associated[key, default: []].append(name) }
        }
        for outcome in wrapped {
            guard let entry = outcome.entry else { continue }
            for declaration in outcome.declarations {
                blocks[groupIndex(ofInterface: declaration.interfaceIndex)].append(
                    render(declaration, yiddish: entry.yiddish, types: prepared.types, associated: associated))
            }
        }
        // Task 0227: the Yiddish macros, after the wrappers of their group (BG §7.5).
        for macro in macros { blocks[groupIndex(ofInterface: macro.interfaceIndex)].append(macro.text) }
        var files: [GeneratedFile] = []
        let compiledByEnglish = Dictionary(uniqueKeysWithValues: modules.map { ($0.english, $0.compiled) })
        for (gi, group) in config.groups.enumerated() {
            let module = modules[gi]
            var text = header + "// \(module.yiddish): Yiddish names for \(group.english).\n\n"
            for name in group.modules {
                // A module public only under another name (SwiftUICore as SwiftUI) cannot be
                // imported; the group's module of that name re-exports it.
                let hidden = prepared.interfaces.indices.contains {
                    prepared.interfaces[$0].module == name
                        && prepared.reads[$0].publicModuleName.map { $0 != name && group.modules.contains($0) } == true
                }
                if !hidden { text += "@_exported import \(name)\n" }
            }
            for reexport in group.reexports { text += "@_exported import \(compiledByEnglish[reexport] ?? reexport)\n" }
            // Other modules the group's interfaces import (BG §7.4).
            var others: [String: Bool] = [:]
            for (index, read) in prepared.reads.enumerated() where groupIndex(ofInterface: index) == gi {
                for (path, preconcurrency) in read.imports {
                    guard path != "Builtin", !path.hasPrefix("_"), !path.contains("."), !group.modules.contains(path)
                    else { continue }
                    // A module of another group is imported as that group's first module: some
                    // (SwiftUICore) may only be imported through it (implementation settled, W07).
                    var name = path
                    if let other = config.group(ofModule: path), let first = other.modules.first { name = first }
                    guard !group.modules.contains(name) else { continue }
                    others[name] = (others[name] ?? false) || preconcurrency
                }
            }
            // `typeImports` (BG §7.4, D-0123): a group one of whose wrappers names the type is compiled
            // with the module loaded, unless the module is its own or is imported already.
            for rule in config.typeImports where !group.modules.contains(rule.module) && others[rule.module] == nil {
                if blocks[gi].contains(where: { names(rule.type, in: $0) }) { others[rule.module] = false }
            }
            for name in others.keys.sorted(by: BibliotekRules.scalarLess) {
                text += (others[name]! ? "@preconcurrency " : "") + "import \(name)\n"
            }
            // D-0057 item 2: the same wrapper is never written twice.
            var written: Set<String> = []
            for block in blocks[gi] where written.insert(block).inserted { text += "\n" + block + "\n" }
            files.append(GeneratedFile(path: "\(module.yiddish)/\(module.yiddish).swift", text: text))
        }
        var umbrella = header + "// \(config.umbrella): every Yiddish wrapper module.\n\n"
        for module in modules { umbrella += "@_exported import \(module.compiled)\n" }
        files.append(GeneratedFile(path: "\(config.umbrella)/\(config.umbrella).swift", text: umbrella))
        return files
    }

    /// True if `text` has the identifier `type` as a whole token: not as a part of a longer identifier.
    static func names(_ type: String, in text: String) -> Bool {
        let scalars = Array(text.unicodeScalars)
        let needle = Array(type.unicodeScalars)
        guard let first = needle.first, scalars.count >= needle.count else { return false }
        func isPart(_ s: Unicode.Scalar) -> Bool { s == "_" || s.properties.isXIDContinue }
        for start in 0...(scalars.count - needle.count) where scalars[start] == first {
            let end = start + needle.count
            guard scalars[start..<end].elementsEqual(needle) else { continue }
            if (start == 0 || !isPart(scalars[start - 1])) && (end == scalars.count || !isPart(scalars[end])) { return true }
        }
        return false
    }

    /// `<args>` of a call (BG §7.3).
    static func arguments(_ parameters: [ReadParameter]) -> String {
        parameters.map { p in
            let value = (p.isInout ? "&" : "") + (p.isPack ? "repeat each " : "") + p.internalName + (p.isAutoclosure ? "()" : "")
            return p.label == "_" ? value : "\(p.label): \(value)"
        }.joined(separator: ", ")
    }

    /// `<params>` of a declaration with the Yiddish labels (BG §7.3).
    static func parameters(_ parameters: [ReadParameter], yiddishLabels: [String]) -> String {
        zip(parameters, yiddishLabels).map { p, label in
            var text = p.attributes.map { $0 + " " } ?? ""
            // A label that is also the internal name is written once (`wrappedValue: Value`): the
            // compiler warns about `wrappedValue wrappedValue` (D-0111 item 2).
            let first = p.label == "_" ? "_" : label
            text += (first == p.internalName ? first : first + " " + p.internalName) + ": " + p.type
            if let value = p.defaultValue { text += " = " + value }
            return text
        }.joined(separator: ", ")
    }

    /// D-0122 item 2: the declaration that names an affected original in the module that uses it,
    /// line by line. It is the wrapper's block (BG §7.3) under `name`, with the original's own
    /// labels, without default values, `@_transparent`, `@_disfavoredOverload` and an access
    /// modifier (internal: a `private` one is removed without whole-module compilation).
    static func anchor(_ d: ReadDeclaration, name: String) -> [String] {
        let m = d.declaringModule
        let topLevel = d.typePath.isEmpty
        let indent = topLevel ? "" : "    "
        var lines: [String] = []
        if !topLevel {
            lines.append("extension \(m)::\(d.typePath.joined(separator: "."))" + (d.extensionWhere.map { " " + $0 } ?? "") + " {")
        }
        lines += d.attributes.map { indent + $0 }
        var plain = d.parameters
        for i in plain.indices { plain[i].defaultValue = nil }
        var signature = indent + d.modifiers.map { $0 + " " }.joined() + "func \(name)\(d.genericClause ?? "")("
        signature += parameters(plain, yiddishLabels: plain.map(\.label)) + ")"
        if let effects = d.effects { signature += " " + effects }
        if let result = d.result { signature += " -> " + result }
        if let whereClause = d.whereClause { signature += " " + whereClause }
        lines.append(signature + " {")
        let receiver = topLevel ? m + "::" : (d.isStatic ? "Self." : "self.")
        lines.append(
            indent + "    " + (d.isThrowing ? "try " : "") + (d.isAsync ? "await " : "") + receiver
                + d.declaration.english.baseName + "(" + arguments(d.parameters) + ")")
        lines.append(indent + "}")
        if !topLevel { lines.append("}") }
        return lines
    }

    /// Task 0157: the local helper of a static wrapper in `extension P where Self == T` (P a protocol),
    /// or nil for every other declaration. An implicit member passed to it is looked up in P, as at an
    /// English call site; `Self.E` would be looked up in T. P's own associated types are tied to
    /// `Self`'s, which tells apart the same name declared for several `Self ==` types.
    static func protocolStaticHelper(
        _ d: ReadDeclaration, typeName: String, topLevel: Bool, types: [String: ReadType], associated: [String: [String]]
    ) -> String? {
        let key = BibliotekGenerating.typeKey(d.declaringModule, d.typePath)
        guard d.isStatic, !topLevel, (d.parentKind ?? types[key]?.kind) == "protocol",
            let constraint = d.extensionWhere, constraint.contains("Self == ")
        else { return nil }
        let names = associated[key] ?? []
        let requirements = names.isEmpty ? "" : " where " + names.map { "S.\($0) == Self.\($0)" }.joined(separator: ", ")
        return "@_transparent func viaProtocol<S: \(typeName)>(_ s: S) -> S\(requirements) { s }"
    }

    static func render(
        _ d: ReadDeclaration, yiddish: Signature, types: [String: ReadType], associated: [String: [String]] = [:]
    ) -> String {
        let m = d.declaringModule
        let typeName = d.typePath.isEmpty ? "" : m + "::" + d.typePath.joined(separator: ".")
        let topLevel = d.typePath.isEmpty
        let indent = topLevel ? "" : "    "
        var lines: [String] = []
        func open() {
            if !topLevel { lines.append("extension \(typeName)" + (d.extensionWhere.map { " " + $0 } ?? "") + " {") }
        }
        func close() {
            if !topLevel { lines.append("}") }
        }
        let y = yiddish.baseName
        let e = d.declaration.english.baseName
        // D-0058: a static member of a class forwards through the module-qualified type (`Self.`
        // there crashes Swift 6.4.2); structs, enums and protocols keep `Self`.
        let isClass = (d.parentKind ?? types[BibliotekGenerating.typeKey(m, d.typePath)]?.kind) == "class"
        let staticBase = isClass ? m + "." + d.typePath.joined(separator: ".") : "Self"
        let receiver = topLevel ? m + "::" : (d.isStatic ? staticBase + "." : "self.")
        let mods = d.modifiers.map { $0 + " " }.joined()
        let attributes = d.attributes.map { indent + $0 }
        let callPrefix = (d.isThrowing ? "try " : "") + (d.isAsync ? "await " : "")
        // D-0061 item 2: disfavored exactly when the original is, or an English call could reach it.
        // D-0084 item 5: or the overload English takes for a call shape it shares is (`familyDisfavored`).
        let disfavored = d.originalIsDisfavored || d.reachableWithoutALabel || d.familyDisfavored ? "@_disfavoredOverload " : ""

        switch d.declaration.kind {
        case .type:
            if d.isAssociatedType {
                lines.append("extension \(typeName) {")
                lines += attributes
                lines.append("    public typealias \(y) = Self.\(e)")
                lines.append("}")
                return lines.joined(separator: "\n")
            }
            var target = m + "::"
            for i in d.typePath.indices {
                let parent = types[BibliotekGenerating.typeKey(m, Array(d.typePath[...i]))]
                target += d.typePath[i]
                if let parameters = parent?.genericParameters, !parameters.isEmpty {
                    target += "<" + parameters.map { $0.hasPrefix("each ") ? "repeat " + $0 : $0 }.joined(separator: ", ") + ">"
                }
                target += "."
            }
            target += e + (d.genericArguments ?? "")
            let generic = d.isProtocol ? "" : (d.genericClause ?? "")
            let whereClause = d.isProtocol ? "" : (d.whereClause.map { " " + $0 } ?? "")
            open()
            lines += attributes
            lines.append(indent + "public typealias \(y)\(generic) = \(target)\(whereClause)")
            close()
        case .function:
            open()
            lines += attributes
            let labels = yiddish.argumentLabels ?? []
            var signature = indent + disfavored + "@_transparent public \(mods)func \(y)\(d.genericClause ?? "")("
            signature += parameters(d.parameters, yiddishLabels: labels) + ")"
            if let effects = d.effects { signature += " " + effects }
            if let result = d.result { signature += " -> " + result }
            if let whereClause = d.whereClause { signature += " " + whereClause }
            lines.append(signature + " {")
            if let helper = protocolStaticHelper(d, typeName: typeName, topLevel: topLevel, types: types, associated: associated) {
                lines.append(indent + "    " + helper)
                lines.append(indent + "    let member = " + callPrefix + "viaProtocol(." + e + "(" + arguments(d.parameters) + "))")
                lines.append(indent + "    return member")
            } else {
                lines.append(indent + "    " + callPrefix + receiver + e + "(" + arguments(d.parameters) + ")")
            }
            lines.append(indent + "}")
            close()
        case .initializer:
            open()
            lines += attributes
            let parentKind = d.parentKind ?? types[BibliotekGenerating.typeKey(m, d.typePath)]?.kind
            let convenience = parentKind == "class" ? "convenience " : ""
            var signature = indent + disfavored + "@_transparent public \(convenience)\(mods)init\(d.failable ?? "")\(d.genericClause ?? "")("
            signature += parameters(d.parameters, yiddishLabels: yiddish.argumentLabels ?? []) + ")"
            if let effects = d.effects { signature += " " + effects }
            if let whereClause = d.whereClause { signature += " " + whereClause }
            lines.append(signature + " {")
            lines.append(indent + "    " + callPrefix + "self.init(" + arguments(d.parameters) + ")")
            lines.append(indent + "}")
            close()
        case .variable, .subscript:
            open()
            lines += attributes
            let access: String
            if d.declaration.kind == .variable {
                lines.append(indent + disfavored + "public \(mods)var \(y): \(d.propertyType ?? "") {")
                access = receiver + e
            } else {
                var signature = indent + disfavored + "public \(mods)subscript\(d.genericClause ?? "")("
                signature += parameters(d.parameters, yiddishLabels: yiddish.argumentLabels ?? []) + ")"
                signature += " -> " + (d.result ?? "")
                if let whereClause = d.whereClause { signature += " " + whereClause }
                lines.append(signature + " {")
                let base = topLevel ? m + "::" : (d.isStatic ? staticBase : "self")
                access = base + "[" + arguments(d.parameters) + "]"
            }
            let getterPrefix = (d.getterThrows ? "try " : "") + (d.getterIsAsync ? "await " : "")
            lines.append(indent + "    @_transparent " + (d.getterModifier.map { $0 + " " } ?? "") + "get"
                + (d.getterEffects.map { " " + $0 } ?? "") + " {")
            // Task 0157: a static property in `extension P where Self == T` reaches P's static, as
            // the English implicit member does; `Self.E` would reach T's own or a refining protocol's.
            if d.declaration.kind == .variable,
                let helper = protocolStaticHelper(d, typeName: typeName, topLevel: topLevel, types: types, associated: associated)
            {
                lines.append(indent + "        " + helper)
                lines.append(indent + "        let member = " + getterPrefix + "viaProtocol(.\(e))")
                lines.append(indent + "        return member")
            } else {
                lines.append(indent + "        " + getterPrefix + access)
            }
            lines.append(indent + "    }")
            if d.settable {
                lines.append(indent + "    @_transparent " + (d.nonmutatingSet ? "nonmutating " : "") + "set {")
                lines.append(indent + "        " + access + " = newValue")
                lines.append(indent + "    }")
                // Task 0158: a compound assignment or an in-place mutation goes through the original's
                // own access (its `modify`, or its getter and setter), once.
                if !d.typeCorrected {
                    lines.append(indent + "    @_transparent " + (d.nonmutatingSet ? "nonmutating " : "") + "_modify {")
                    lines.append(indent + "        yield &" + access)
                    lines.append(indent + "    }")
                }
            }
            lines.append(indent + "}")
            close()
        case .enumCase:
            open()
            lines += attributes
            if d.declaration.english.argumentLabels == nil {
                lines.append(indent + "public static var \(y): Self {")
                lines.append(indent + "    @_transparent get {")
                lines.append(indent + "        .\(e)")
                lines.append(indent + "    }")
                lines.append(indent + "}")
            } else {
                lines.append(indent + "@_transparent public static func \(y)("
                    + parameters(d.parameters, yiddishLabels: yiddish.argumentLabels ?? []) + ") -> Self {")
                lines.append(indent + "    .\(e)(" + arguments(d.parameters) + ")")
                lines.append(indent + "}")
            }
            close()
        }
        return lines.joined(separator: "\n")
    }
}
