// Internal: the loader of dictionary 5, bibliotek/macros-and-selectors.yaml (BG §12.1).

enum MacroSelectorLoader {

    static func load(_ source: SourceText) throws(BibliotekError) -> [MacroSelectorDictionary.Entry] {
        let file = try BibliotekYAML(source)
        let top = try file.topLevel(
            known: ["format", "macros", "library-macros", "selectors", "key-path-roots"]
                + MacroSelectorDictionary.nameSections.map(\.key),
            required: ["macros", "selectors"])
        var result: [MacroSelectorDictionary.Entry] = []
        for item in try file.items(top["macros"]!, key: "macros") {
            try item.checkKeys(
                known: ["english", "yiddish", "module", "arguments", "task"],
                required: ["english", "yiddish", "module", "task"])
            let (english, yiddish) = try names(item)
            let module = try item.string("module") ?? ""
            guard SignatureGrammar.isASCIIIdentifier(module) else {
                throw .invalidValue(item.location, key: "module", problem: "not an identifier")
            }
            var argumentsInEnglish = false
            if let arguments = try item.string("arguments") {
                guard arguments == "english" else { throw .invalidValue(item.location, key: "arguments", problem: "not english") }
                argumentsInEnglish = true
            }
            let task = try task(item)
            result.append(MacroSelectorDictionary.Entry(
                entry: DictionaryEntry(
                    dictionary: .macrosAndSelectors, namespace: MacroSelectorDictionary.macroNamespace, english: english,
                    yiddish: yiddish, location: item.location),
                task: task, argumentsInEnglish: argumentsInEnglish, module: module))
        }
        // `library-macros:` (BG §12.1c; task 0227), optional: the macros ביבליאָטעק declares under
        // their Yiddish name. `{english, yiddish, module}`, and `arguments: english` with its
        // `arguments-task`. No `task`: the name is never written in English.
        if let node = top["library-macros"] {
            for item in try file.items(node, key: "library-macros") {
                try item.checkKeys(
                    known: ["english", "yiddish", "module", "arguments", "arguments-task"],
                    required: ["english", "yiddish", "module"])
                let (english, yiddish) = try names(item)
                guard english.argumentLabels == nil else {
                    throw .invalidValue(item.location, key: "english", problem: "not a plain name")
                }
                let module = try item.string("module") ?? ""
                guard SignatureGrammar.isASCIIIdentifier(module) else {
                    throw .invalidValue(item.location, key: "module", problem: "not an identifier")
                }
                var argumentsInEnglish = false
                var task = ""
                if let arguments = try item.string("arguments") {
                    guard arguments == "english" else {
                        throw .invalidValue(item.location, key: "arguments", problem: "not english")
                    }
                    argumentsInEnglish = true
                    task = try item.string("arguments-task") ?? ""
                    guard BibliotekRules.isTaskID(task) else {
                        throw .invalidValue(item.location, key: "arguments-task", problem: "not a task id")
                    }
                } else if try item.string("arguments-task") != nil {
                    throw .invalidValue(item.location, key: "arguments-task", problem: "without arguments: english")
                }
                result.append(MacroSelectorDictionary.Entry(
                    entry: DictionaryEntry(
                        dictionary: .macrosAndSelectors, namespace: MacroSelectorDictionary.macroNamespace, english: english,
                        yiddish: yiddish, location: item.location),
                    task: task, argumentsInEnglish: argumentsInEnglish, keepsName: true, module: module))
            }
        }
        for item in try file.items(top["selectors"]!, key: "selectors") {
            try item.checkKeys(known: ["type", "english", "yiddish", "task"], required: ["type", "english", "yiddish", "task"])
            let (english, yiddish) = try names(item)
            let type = try item.string("type") ?? ""
            guard SignatureGrammar.isValidNamespace(type) else {
                throw .invalidValue(item.location, key: "type", problem: "not a namespace")
            }
            let task = try task(item)
            result.append(MacroSelectorDictionary.Entry(
                entry: DictionaryEntry(
                    dictionary: .macrosAndSelectors,
                    namespace: MacroSelectorDictionary.selectorNamespace(of: Namespace(type)), english: english,
                    yiddish: yiddish, location: item.location),
                task: task, argumentsInEnglish: false))
        }
        // The sections W09 added (BG §12.1a): optional, in this fixed order, each in file order.
        for section in MacroSelectorDictionary.nameSections {
            guard let node = top[section.key] else { continue }
            let hasTask = section.namespace != MacroSelectorDictionary.implicitNameNamespace
            for item in try file.items(node, key: section.key) {
                try item.checkKeys(
                    known: hasTask ? ["english", "yiddish", "task"] : ["english", "yiddish"],
                    required: hasTask ? ["english", "yiddish", "task"] : ["english", "yiddish"])
                let englishText = try item.string("english") ?? ""
                guard SignatureGrammar.isASCIIIdentifier(englishText) else {
                    throw .invalidValue(item.location, key: "english", problem: "not an identifier")
                }
                if !hasTask, !MacroSelectorDictionary.implicitNames.contains(englishText) {
                    throw .invalidValue(item.location, key: "english", problem: "not an implicit name")
                }
                let (english, yiddish) = try names(item)
                result.append(MacroSelectorDictionary.Entry(
                    entry: DictionaryEntry(
                        dictionary: .macrosAndSelectors, namespace: section.namespace, english: english,
                        yiddish: yiddish, location: item.location),
                    task: hasTask ? try task(item) : "", argumentsInEnglish: false))
            }
        }
        // `key-path-roots:` (BG §12.1b; task 0156), optional, last: `{type, english, yiddish}`.
        if let node = top["key-path-roots"] {
            for item in try file.items(node, key: "key-path-roots") {
                try item.checkKeys(known: ["type", "english", "yiddish"], required: ["type", "english", "yiddish"])
                let (english, yiddish) = try names(item)
                let type = try item.string("type") ?? ""
                guard SignatureGrammar.isValidNamespace(type) else {
                    throw .invalidValue(item.location, key: "type", problem: "not a namespace")
                }
                result.append(MacroSelectorDictionary.Entry(
                    entry: DictionaryEntry(
                        dictionary: .macrosAndSelectors,
                        namespace: MacroSelectorDictionary.keyPathRootNamespace(of: Namespace(type)), english: english,
                        yiddish: yiddish, location: item.location),
                    task: "", argumentsInEnglish: false))
            }
        }
        do {
            _ = try NameMap(entries: result.map(\.entry))
        } catch {
            throw .nameMap(error)
        }
        return result
    }

    static func names(_ item: BibliotekYAMLItem) throws(BibliotekError) -> (Signature, Signature) {
        guard let english = BibliotekRules.englishSignature(try item.string("english") ?? "") else {
            throw .invalidValue(item.location, key: "english", problem: "not a signature")
        }
        let text = try item.string("yiddish") ?? ""
        if text.unicodeScalars.contains(where: Orthography.isForbiddenInName) {
            throw .invalidValue(item.location, key: "yiddish", problem: "format character")
        }
        guard BibliotekRules.sameScalars(Orthography.normalize(text), text) else {
            throw .invalidValue(item.location, key: "yiddish", problem: "not stored form")
        }
        guard let yiddish = SignatureGrammar.parse(text) else {
            throw .invalidValue(item.location, key: "yiddish", problem: "not a signature")
        }
        let sameShape: Bool
        switch (english.argumentLabels, yiddish.argumentLabels) {
        case (nil, nil): sameShape = true
        case let (e?, y?): sameShape = e.count == y.count
        default: sameShape = false
        }
        guard sameShape else { throw .invalidValue(item.location, key: "yiddish", problem: "shape differs") }
        return (english, yiddish)
    }

    static func task(_ item: BibliotekYAMLItem) throws(BibliotekError) -> String {
        let task = try item.string("task") ?? ""
        guard BibliotekRules.isTaskID(task) else { throw .invalidValue(item.location, key: "task", problem: "not a task id") }
        return task
    }
}
