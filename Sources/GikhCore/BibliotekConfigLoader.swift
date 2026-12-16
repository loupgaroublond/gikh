// Internal: the loaders of bibliotek/config.yaml (BG §4) and bibliotek/selection.yaml (BG §5).

enum BibliotekConfigLoader {

    static func load(_ source: SourceText) throws(BibliotekError) -> BibliotekConfig {
        let file = try BibliotekYAML(source)
        let keys = ["format", "deploymentTarget", "umbrella", "groups", "interfaces", "fallbackTasks"]
        // `typeImports` is optional (D-0123).
        let top = try file.topLevel(known: keys + ["typeImports"], required: keys)

        var deploymentTarget = ""
        var umbrella = ""
        var groups: [WrapperGroup] = []
        var interfaces: [(InterfaceLocation, SourceLocation)] = []
        var fallbackTasks: [FallbackClass: String] = [:]
        var typeImports: [TypeImport] = []

        // Values in document order.
        guard let root = file.yaml.root, case .mapping(let mapping) = root else { return try fail(file) }
        for pair in mapping {
            let key = pair.key.scalarText ?? ""
            let node = pair.value
            switch key {
            case "deploymentTarget":
                deploymentTarget = try file.scalar(node, key: key)
                let parts = deploymentTarget.split(separator: ".", omittingEmptySubsequences: false)
                guard !parts.isEmpty, parts.allSatisfy({ !$0.isEmpty && $0.unicodeScalars.allSatisfy(HebrewText.isASCIIDigit) })
                else { throw .invalidValue(file.location(of: node), key: key, problem: "not a version") }
            case "umbrella":
                umbrella = try file.scalar(node, key: key)
                guard !HebrewText.isBlank(umbrella) else {
                    throw .invalidValue(file.location(of: node), key: key, problem: "empty")
                }
            case "groups":
                for item in try file.items(node, key: key) {
                    try item.checkKeys(known: ["english", "modules", "reexports"], required: ["english", "modules", "reexports"])
                    let english = try item.string("english") ?? ""
                    guard SignatureGrammar.isASCIIIdentifier(english) else {
                        throw .invalidValue(item.location, key: "english", problem: "not an identifier")
                    }
                    let modules = try item.strings("modules") ?? []
                    guard !modules.isEmpty else { throw .invalidValue(item.location, key: "modules", problem: "empty") }
                    for module in modules where !SignatureGrammar.isASCIIIdentifier(module) {
                        throw .invalidValue(item.location, key: "modules", problem: "not an identifier")
                    }
                    let reexports = try item.strings("reexports") ?? []
                    for reexport in reexports where !SignatureGrammar.isASCIIIdentifier(reexport) {
                        throw .invalidValue(item.location, key: "reexports", problem: "not an identifier")
                    }
                    groups.append(WrapperGroup(english: english, modules: modules, reexports: reexports))
                }
            case "interfaces":
                for item in try file.items(node, key: key) {
                    try item.checkKeys(known: ["module", "sdk", "clang", "file", "submodule"], required: ["module"])
                    let module = try item.string("module") ?? ""
                    guard SignatureGrammar.isASCIIIdentifier(module) else {
                        throw .invalidValue(item.location, key: "module", problem: "not an identifier")
                    }
                    let given = ["sdk", "clang", "file"].filter { item.value($0) != nil }
                    guard given.count == 1 else {
                        throw .invalidValue(item.location, key: "module", problem: "needs exactly one of sdk, clang, file")
                    }
                    let source: InterfaceSource
                    switch given[0] {
                    case "sdk":
                        let path = try item.string("sdk") ?? ""
                        guard !HebrewText.isBlank(path) else { throw .invalidValue(item.location, key: "sdk", problem: "empty") }
                        source = .sdkSwiftInterface(path: path)
                    case "clang":
                        guard try item.string("clang") == "true" else {
                            throw .invalidValue(item.location, key: "clang", problem: "not true")
                        }
                        source = .clangSynthesized
                    default:
                        let path = try item.string("file") ?? ""
                        guard !HebrewText.isBlank(path) else { throw .invalidValue(item.location, key: "file", problem: "empty") }
                        source = .file(path: path)
                    }
                    // Task 0222: `submodule:` only with `clang: true`, a dotted path of identifiers.
                    var submodule: String?
                    if item.value("submodule") != nil {
                        let path = try item.string("submodule") ?? ""
                        guard source == .clangSynthesized else {
                            throw .invalidValue(item.location, key: "submodule", problem: "only with clang")
                        }
                        guard path.split(separator: ".", omittingEmptySubsequences: false)
                            .allSatisfy({ SignatureGrammar.isASCIIIdentifier(String($0)) })
                        else {
                            throw .invalidValue(item.location, key: "submodule", problem: "not an identifier")
                        }
                        submodule = path
                    }
                    interfaces.append((InterfaceLocation(module: module, source: source, submodule: submodule), item.location))
                }
            case "fallbackTasks":
                for item in try file.items(node, key: key) {
                    try item.checkKeys(known: ["class", "task"], required: ["class", "task"])
                    guard let fallbackClass = FallbackClass(rawValue: try item.string("class") ?? "") else {
                        throw .invalidValue(item.location, key: "class", problem: "unknown fallback class")
                    }
                    let task = try item.string("task") ?? ""
                    guard BibliotekRules.isTaskID(task) else {
                        throw .invalidValue(item.location, key: "task", problem: "not a task id")
                    }
                    guard fallbackTasks[fallbackClass] == nil else {
                        throw .invalidValue(item.location, key: "class", problem: "listed twice")
                    }
                    fallbackTasks[fallbackClass] = task
                }
            case "typeImports":
                for item in try file.items(node, key: key) {
                    try item.checkKeys(known: ["type", "module"], required: ["type", "module"])
                    let type = try item.string("type") ?? ""
                    let module = try item.string("module") ?? ""
                    guard SignatureGrammar.isASCIIIdentifier(type) else {
                        throw .invalidValue(item.location, key: "type", problem: "not an identifier")
                    }
                    guard SignatureGrammar.isASCIIIdentifier(module) else {
                        throw .invalidValue(item.location, key: "module", problem: "not an identifier")
                    }
                    typeImports.append(TypeImport(type: type, module: module))
                }
            default:
                break
            }
        }
        _ = top

        // Cross-checks.
        let allModules = Set(groups.flatMap(\.modules))
        for (interface, location) in interfaces where !allModules.contains(interface.module) {
            throw .invalidValue(location, key: "module", problem: "module in no group")
        }
        var groupOfModule: [String: String] = [:]
        for group in groups {
            for module in group.modules {
                if let first = groupOfModule[module] {
                    throw .moduleInTwoGroups(module: module, first: first, second: group.english)
                }
                groupOfModule[module] = group.english
            }
        }
        let groupNames = Set(groups.map(\.english))
        for group in groups {
            for reexport in group.reexports where reexport == group.english || !groupNames.contains(reexport) {
                throw .unknownReexport(group: group.english, reexport: reexport)
            }
        }
        return BibliotekConfig(
            groups: groups, interfaces: interfaces.map(\.0), umbrella: umbrella, deploymentTarget: deploymentTarget,
            fallbackTasks: fallbackTasks, typeImports: typeImports)
    }

    private static func fail(_ file: BibliotekYAML) throws(BibliotekError) -> BibliotekConfig {
        throw .malformed(file.location(1), key: "", expected: "mapping")
    }

    static func loadSelection(_ source: SourceText) throws(BibliotekError) -> [SelectedSymbol] {
        let file = try BibliotekYAML(source)
        let top = try file.topLevel(known: ["format", "symbols"], required: ["symbols"])
        var result: [SelectedSymbol] = []
        for item in try file.items(top["symbols"]!, key: "symbols") {
            try item.checkKeys(known: ["namespace", "english", "senses"], required: ["namespace", "english"])
            let namespace = try item.string("namespace") ?? ""
            guard SignatureGrammar.isValidNamespace(namespace) else {
                throw .invalidValue(item.location, key: "namespace", problem: "not a namespace")
            }
            guard let english = BibliotekRules.englishSignature(try item.string("english") ?? "") else {
                throw .invalidValue(item.location, key: "english", problem: "not a signature")
            }
            var senses: [String: String] = [:]
            if let node = item.value("senses") {
                guard case .mapping(let mapping) = node else {
                    throw .malformed(item.location, key: "senses", expected: "mapping")
                }
                for pair in mapping {
                    guard let word = pair.key.scalarText, BibliotekRules.isLookupKey(word) else {
                        throw .invalidValue(item.location, key: "senses", problem: "not an English word")
                    }
                    guard let tag = pair.value.scalarText else {
                        throw .malformed(item.location, key: "senses", expected: "mapping")
                    }
                    guard !HebrewText.isBlank(tag) else {
                        throw .invalidValue(item.location, key: "senses", problem: "empty")
                    }
                    senses[word] = tag
                }
            }
            result.append(
                SelectedSymbol(namespace: Namespace(namespace), english: english, location: item.location, senses: senses))
        }
        var first: [String: SourceLocation] = [:]
        for symbol in result {
            let key = symbol.namespace.path + " " + symbol.english.text
            if let earlier = first[key] {
                throw .selectedTwice(
                    namespace: symbol.namespace, english: symbol.english, first: earlier, second: symbol.location)
            }
            first[key] = symbol.location
        }
        return result
    }
}
