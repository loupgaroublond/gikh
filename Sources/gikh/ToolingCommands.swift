import Foundation
import GikhCore

// The command-line side of `gikh scan`, `gikh audit` and `gikh lexicon --add`, `--scan`,
// `--suggest`. Specification: docs/tooling.md (cited as TL §N). Dispatch is in `main.swift` and
// `LexiconCommand.swift`.

// MARK: - Shared helpers

private struct ToolFailure: Error {
    var message: String
    var status: Int32
}

private func stderrLine(_ line: String) {
    FileHandle.standardError.write(Data((line + "\n").utf8))
}

private func stdout(_ text: String) {
    FileHandle.standardOutput.write(Data(text.utf8))
}

private func usageError(_ message: String) -> Int32 {
    stderrLine("gikh: \(message)\n\(usage)")
    return 64
}

/// Hand-parsed options (D-0015): `--name value` options, flags, and operands. An unknown option or
/// a missing value is a usage error.
private struct ParsedArguments {
    var values: [(name: String, value: String, operandIndex: Int)] = []
    var flags: Set<String> = []
    var operands: [String] = []

    func last(_ name: String) -> String? { values.last { $0.name == name }?.value }
    func all(_ name: String) -> [String] { values.filter { $0.name == name }.map(\.value) }
    func has(_ name: String) -> Bool { values.contains { $0.name == name } }
}

private func parse(
    _ arguments: [String], command: String, options: Set<String>, flags: Set<String> = [], repeatable: Set<String> = []
) -> Result<ParsedArguments, ToolFailure> {
    var parsed = ParsedArguments()
    var i = 0
    while i < arguments.count {
        let argument = arguments[i]
        if argument.hasPrefix("--") {
            if flags.contains(argument) {
                parsed.flags.insert(argument)
            } else if options.contains(argument) {
                guard i + 1 < arguments.count else {
                    return .failure(ToolFailure(message: "\(command): \(argument) needs a value", status: 64))
                }
                if !repeatable.contains(argument), parsed.has(argument) {
                    return .failure(ToolFailure(message: "\(command): \(argument) given twice", status: 64))
                }
                parsed.values.append((argument, arguments[i + 1], parsed.operands.count - 1))
                i += 1
            } else {
                return .failure(ToolFailure(message: "\(command): unknown option '\(argument)'", status: 64))
            }
        } else {
            parsed.operands.append(argument)
        }
        i += 1
    }
    return .success(parsed)
}

private func readSource(_ path: String) throws(ToolFailure) -> SourceText {
    guard let data = FileManager.default.contents(atPath: absoluteURL(path).path),
        let text = String(validating: data, as: UTF8.self)
    else { throw ToolFailure(message: "\(path): error: cannot read the file as UTF-8", status: 2) }
    return SourceText(text: text, file: path)
}

private func isDirectory(_ path: String) -> Bool {
    var isDirectory: ObjCBool = false
    return FileManager.default.fileExists(atPath: absoluteURL(path).path, isDirectory: &isDirectory) && isDirectory.boolValue
}

private func describe(_ error: BibliotekError, file: String) -> String {
    let text = describe(error)
    return text.hasPrefix(file) ? text : "\(file): \(text)"
}

private func describe(_ error: ToolingError) -> String {
    switch error {
    case .noIndexStore(let directory):
        return "no index store under \(directory) (build with indexing: swift build --enable-index-store, "
            + "or xcodebuild with -derivedDataPath)"
    case .severalIndexStores(let directory, let candidates):
        return "several index stores under \(directory): " + candidates.joined(separator: ", ")
    case .indexStoreLibraryUnavailable(let path):
        return "cannot load libIndexStore.dylib (\(path))"
    case .malformedIndexDump(let line, let reason):
        return "index dump line \(line): \(reason)"
    case .malformedSymbolGraph(let file, let reason):
        return "\(file): malformed symbol graph: \(reason)"
    case .symbolGraphExtractionFailed(let module, let status, let standardError):
        return "swift-symbolgraph-extract failed for \(module) (exit \(status)):\n\(standardError)"
    case .unreadable(let path):
        return "\(path): error: cannot read the file"
    case .invalidInput(let file, let message):
        return "\(file): \(message)"
    }
}

private func loadConfig(_ path: String) throws(ToolFailure) -> BibliotekConfig {
    let source = try readSource(path)
    do {
        return try BibliotekConfig.load(source)
    } catch {
        throw ToolFailure(message: describe(error, file: path), status: 2)
    }
}

private func loadManifest(_ path: String?) throws(ToolFailure) -> BibliotekManifest {
    guard let path else { return CompiledBibliotek.manifest }
    let source = try readSource(path)
    do {
        return try BibliotekManifest.load(source)
    } catch {
        throw ToolFailure(message: describe(error, file: path), status: 2)
    }
}

private func loadMacros(_ path: String?) throws(ToolFailure) -> [MacroSelectorDictionary.Entry] {
    guard let path else { return CompiledBibliotek.macrosAndSelectors }
    let source = try readSource(path)
    do {
        return try MacroSelectorDictionary.load(source)
    } catch {
        throw ToolFailure(message: describe(error, file: path), status: 2)
    }
}

private func loadSelection(_ path: String) throws(ToolFailure) -> [SelectedSymbol] {
    let source = try readSource(path)
    do {
        return try BibliotekSelection.load(source)
    } catch {
        throw ToolFailure(message: describe(error, file: path), status: 2)
    }
}

private func loadLexicon(_ directory: String) throws(ToolFailure) -> Lexicon {
    do {
        return try Lexicon.load(directory: absoluteURL(directory))
    } catch {
        throw ToolFailure(message: describe(error), status: 2)
    }
}

/// Runs a process and returns (status, standard output, standard error).
private func run(_ executable: String, _ arguments: [String]) -> (status: Int32, out: String, err: String) {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: executable)
    process.arguments = arguments
    let errorFile = FileManager.default.temporaryDirectory.appendingPathComponent("gikh-tool-\(UUID().uuidString).err")
    FileManager.default.createFile(atPath: errorFile.path, contents: nil)
    defer { try? FileManager.default.removeItem(at: errorFile) }
    let output = Pipe()
    process.standardOutput = output
    process.standardInput = FileHandle.nullDevice
    guard let errorHandle = try? FileHandle(forWritingTo: errorFile) else { return (127, "", "cannot open a temporary file") }
    process.standardError = errorHandle
    do {
        try process.run()
    } catch {
        return (127, "", "\(executable): \(error.localizedDescription)")
    }
    let data = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    try? errorHandle.close()
    let errData = (try? Data(contentsOf: errorFile)) ?? Data()
    return (process.terminationStatus, String(decoding: data, as: UTF8.self), String(decoding: errData, as: UTF8.self))
}

// MARK: - Symbol graphs (TL §3.3 step 3)

private struct SDK {
    var path: String
    var version: String

    static func current() throws(ToolFailure) -> SDK {
        let result = run("/usr/bin/xcrun", ["--sdk", "macosx", "--show-sdk-path"])
        let path = result.out.trimmingCharacters(in: .whitespacesAndNewlines)
        guard result.status == 0, !path.isEmpty else {
            throw ToolFailure(message: "xcrun --sdk macosx --show-sdk-path failed: \(result.err)", status: 2)
        }
        guard let data = FileManager.default.contents(atPath: path + "/SDKSettings.json"),
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let version = json["Version"] as? String
        else { throw ToolFailure(message: "no Version in \(path)/SDKSettings.json", status: 2) }
        return SDK(path: path, version: version)
    }
}

func extractSymbolGraphs(
    module: String, sdkPath: String, sdkVersion: String, searchPaths: [String], cache: String
) throws(ToolingError) -> [String] {
    try extractSymbolGraphs(
        module: module, sdkPath: sdkPath, sdkVersion: sdkVersion, searchPaths: searchPaths, cache: cache,
        target: "arm64-apple-macosx27.0")
}

private func graphFiles(in directory: String) -> [String] {
    ((try? FileManager.default.contentsOfDirectory(atPath: directory)) ?? [])
        .filter { $0.hasSuffix(".symbols.json") }
        .map { directory + "/" + $0 }
}

private func extractSymbolGraphs(
    module: String, sdkPath: String, sdkVersion: String, searchPaths: [String], cache: String, target: String
) throws(ToolingError) -> [String] {
    let directory = absoluteURL(cache).path + "/" + sdkVersion + "/" + module
    let marker = directory + "/.complete"
    if FileManager.default.fileExists(atPath: marker) { return graphFiles(in: directory) }
    try? FileManager.default.removeItem(atPath: directory)
    do {
        try FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
    } catch {
        throw .unreadable(path: directory)
    }
    var arguments = [
        "swift-symbolgraph-extract", "-module-name", module, "-target", target, "-sdk", sdkPath, "-output-dir", directory,
        "-minimum-access-level", "public", "-skip-synthesized-members", "-skip-inherited-docs",
    ]
    for path in searchPaths { arguments += ["-I", path] }
    let result = run("/usr/bin/xcrun", arguments)
    guard result.status == 0 else {
        try? FileManager.default.removeItem(atPath: directory)
        throw .symbolGraphExtractionFailed(module: module, status: result.status, standardError: result.err)
    }
    FileManager.default.createFile(atPath: marker, contents: Data())
    return graphFiles(in: directory)
}

/// Directories under `root` (at most six levels down) that contain a `<module>.swiftmodule`.
private func moduleSearchPaths(under root: String, module: String) -> [String] {
    var result: [String] = []
    guard let enumerator = FileManager.default.enumerator(atPath: root) else { return [] }
    while let relative = enumerator.nextObject() as? String {
        if enumerator.level > 7 {
            enumerator.skipDescendants()
            continue
        }
        let name = (relative as NSString).lastPathComponent
        if name == module + ".swiftmodule" {
            let parent = (root as NSString).appendingPathComponent((relative as NSString).deletingLastPathComponent)
            if !result.contains(parent) { result.append(parent) }
            enumerator.skipDescendants()
        } else if name.hasSuffix(".swiftmodule") || name == "index" || name == "Index.noindex" || name.hasSuffix(".dSYM") {
            enumerator.skipDescendants()
        }
    }
    return result.sorted()
}

/// The `-module-name` of a textual interface.
private func interfaceModuleName(_ text: String) -> String? {
    guard let range = text.range(of: "-module-name ") else { return nil }
    let rest = text[range.upperBound...]
    let name = rest.prefix { !$0.isWhitespace }
    return name.isEmpty ? nil : String(name)
}

/// Builds the symbol table (TL §3.3 step 3a, 3b): every module of every configured group, with
/// `-I` for the build directories that hold its `.swiftmodule` and for each textual interface.
private struct SymbolTableBuilder {
    var config: BibliotekConfig
    var sdk: SDK
    var cache: String
    var buildDirectories: [String]
    var interfaceDirectories: [String: String] = [:]
    var extracted: Set<String> = []
    var files: [String] = []

    init(config: BibliotekConfig, cache: String, buildDirectories: [String], interfaces: [String]) throws(ToolFailure) {
        self.config = config
        self.cache = cache
        self.buildDirectories = buildDirectories
        sdk = try SDK.current()
        var interfacePaths = interfaces
        // A configured module whose interface is a committed file (ArgumentParser) is read from that
        // file when no build provides its module (implementation choice, docs/tooling.md §9).
        for location in config.interfaces {
            if case .file(let path) = location.source, FileManager.default.fileExists(atPath: absoluteURL(path).path) {
                interfacePaths.append(path)
            }
        }
        for path in interfacePaths {
            let source = try readSource(path)
            guard let module = interfaceModuleName(source.text) else {
                throw ToolFailure(message: "\(path): no -module-name in the interface", status: 2)
            }
            if interfaceDirectories[module] != nil { continue }
            let directory = absoluteURL(cache).path + "/interfaces"
            let moduleDirectory = directory + "/\(module).swiftmodule"
            do {
                try FileManager.default.createDirectory(atPath: moduleDirectory, withIntermediateDirectories: true)
                let file = moduleDirectory + "/arm64-apple-macos.swiftinterface"
                if FileManager.default.contents(atPath: file) != Data(source.text.utf8) {
                    try Data(source.text.utf8).write(to: URL(fileURLWithPath: file), options: .atomic)
                }
            } catch {
                throw ToolFailure(message: "\(moduleDirectory): error: cannot write the interface copy", status: 2)
            }
            interfaceDirectories[module] = directory
        }
    }

    var target: String { "arm64-apple-macosx" + config.deploymentTarget }

    func searchPaths(for module: String) -> [String] {
        var paths: [String] = []
        for directory in buildDirectories { paths += moduleSearchPaths(under: absoluteURL(directory).path, module: module) }
        if let interface = interfaceDirectories[module], paths.isEmpty { paths.append(interface) }
        return paths
    }

    /// Whether the module comes from outside the SDK and nothing provides it.
    func isUnavailable(_ module: String) -> Bool {
        let fromFile = config.interfaces.contains { location in
            guard location.module == module, case .file = location.source else { return false }
            return true
        }
        return fromFile && searchPaths(for: module).isEmpty
    }

    mutating func extract(_ module: String, required: Bool) throws(ToolFailure) {
        guard extracted.insert(module).inserted else { return }
        do {
            files += try extractSymbolGraphs(
                module: module, sdkPath: sdk.path, sdkVersion: sdk.version, searchPaths: searchPaths(for: module),
                cache: cache, target: target)
        } catch {
            if required { throw ToolFailure(message: describe(error), status: 2) }
        }
    }

    mutating func initialTable() throws(ToolFailure) -> SymbolGraphTable {
        for group in config.groups {
            for module in group.modules {
                if isUnavailable(module) {
                    stderrLine("gikh: note: no build or interface provides \(module); its symbols are not resolved")
                    extracted.insert(module)
                    continue
                }
                try extract(module, required: true)
            }
        }
        return try table(of: files)
    }

    /// The graph texts of `paths`, sorted by file name (Unicode scalars).
    func sources(of paths: [String]) throws(ToolFailure) -> [SourceText] {
        let sorted = paths.sorted {
            (($0 as NSString).lastPathComponent).unicodeScalars.lexicographicallyPrecedes(
                (($1 as NSString).lastPathComponent).unicodeScalars)
        }
        var sources: [SourceText] = []
        for path in sorted {
            guard let data = FileManager.default.contents(atPath: path) else {
                throw ToolFailure(message: "\(path): error: cannot read the symbol graph", status: 2)
            }
            sources.append(SourceText(text: String(decoding: data, as: UTF8.self), file: (path as NSString).lastPathComponent))
        }
        return sources
    }

    func table(of paths: [String]) throws(ToolFailure) -> SymbolGraphTable {
        let graphs = try sources(of: paths)
        do {
            return try SymbolGraphTable(graphs: graphs)
        } catch {
            throw ToolFailure(message: describe(error), status: 2)
        }
    }

    /// TL §3.3 step 3c: extracts the modules the uses name and the table does not know, once.
    mutating func extendOnDemand(
        _ table: inout SymbolGraphTable, occurrences: [IndexOccurrence], isProjectFile: (String) -> Bool,
        excluded: Set<String>, projectModules: Set<String>
    ) throws(ToolFailure) {
        let modules = IndexResolution.modulesToExtract(
            occurrences: occurrences, isProjectFile: isProjectFile, excludedUSRs: excluded, table: table,
            known: projectModules.union(extracted))
        guard !modules.isEmpty else { return }
        let before = files.count
        for module in modules { try extract(module, required: false) }
        let added = Array(files[before...])
        guard !added.isEmpty else { return }
        let graphs = try sources(of: added)
        do {
            try table.add(graphs: graphs)
        } catch {
            throw ToolFailure(message: describe(error), status: 2)
        }
    }
}

/// A project file (TL §3.3): relative, and no component starts with `.`.
private func isProjectFile(_ path: String) -> Bool {
    if path.hasPrefix("/") { return false }
    return !path.split(separator: "/", omittingEmptySubsequences: false).contains { $0.hasPrefix(".") }
}

private func lastComponent(_ path: String) -> String {
    absoluteURL(path).lastPathComponent
}

// MARK: - gikh scan (TL §3.7)

func scanCommand(_ arguments: [String]) -> Int32 {
    let options: Set<String> = [
        "--built", "--interface", "--format", "--config", "--manifest", "--macros", "--selection", "--lexicon", "--cache",
    ]
    let parsed: ParsedArguments
    switch parse(arguments, command: "scan", options: options, flags: ["--dump-index"], repeatable: ["--built", "--interface"]) {
    case .success(let value): parsed = value
    case .failure(let failure): return usageError(failure.message)
    }
    guard !parsed.operands.isEmpty else { return usageError("scan needs at least one project directory") }
    // Each --built applies to the project before it.
    var built = [String?](repeating: nil, count: parsed.operands.count)
    for value in parsed.values where value.name == "--built" {
        guard value.operandIndex >= 0 else { return usageError("scan: --built must follow a project") }
        guard built[value.operandIndex] == nil else { return usageError("scan: two --built for one project") }
        built[value.operandIndex] = value.value
    }
    let withBuild = built.compactMap { $0 }.count
    guard withBuild == 0 || withBuild == built.count else {
        return usageError("scan: give --built for every project or for none")
    }
    let formatText = parsed.last("--format") ?? "table"
    guard let format = ScanFormat(rawValue: formatText) else {
        return usageError("scan: unknown format '\(formatText)' (table, yaml or diff)")
    }
    do throws(ToolFailure) {
        for project in parsed.operands where !isDirectory(project) {
            throw ToolFailure(message: "\(project): error: not a directory", status: 2)
        }
        if parsed.flags.contains("--dump-index") {
            guard let directory = built[0] else { throw ToolFailure(message: "scan: --dump-index needs --built", status: 64) }
            let reader = try locate(directory)
            stdout(IndexDump.text(of: try occurrences(reader, root: parsed.operands[0])))
            return 0
        }
        let config = try loadConfig(parsed.last("--config") ?? "bibliotek/config.yaml")
        let manifest = try loadManifest(parsed.last("--manifest") ?? "bibliotek/manifest.yaml")
        let macros = try loadMacros(parsed.last("--macros") ?? "bibliotek/macros-and-selectors.yaml")
        let lexiconDirectory = parsed.last("--lexicon") ?? "lexicon"
        let lexicon: Lexicon? = isDirectory(lexiconDirectory) ? try loadLexicon(lexiconDirectory) : nil
        let selectionPath = parsed.last("--selection") ?? "bibliotek/selection.yaml"
        var selection: [SelectedSymbol] = []
        if format == .diff || (format == .yaml && parsed.has("--selection")) {
            selection = try loadSelection(selectionPath)
        }
        let dictionaries = ScanDictionaries(config: config, manifest: manifest, macros: macros, lexicon: lexicon)
        var reports: [ScanReport] = []
        if withBuild == 0 {
            for project in parsed.operands {
                let sources = try swiftSources(in: project)
                let resolution: SymbolResolution
                do {
                    resolution = try SyntacticResolution(sources: sources).resolve()
                } catch {
                    throw ToolFailure(message: describe(error), status: 2)
                }
                reports.append(ScanReport.build(label: lastComponent(project), resolution: resolution, dictionaries: dictionaries))
            }
        } else {
            var readers: [IndexStoreReader] = []
            for (index, project) in parsed.operands.enumerated() {
                let reader = try locate(built[index]!)
                // TL §3.2.4: a store without a unit for a source file would hide that file's uses.
                let missing = IndexStoreCompleteness.missing(
                    sources: swiftFiles(in: project), unitFiles: try unitFiles(reader, root: project))
                guard missing.isEmpty else {
                    throw ToolFailure(
                        message: "scan: the index store under \(built[index]!) is incomplete: no unit for "
                            + IndexStoreCompleteness.list(missing) + incompleteStoreAdvice,
                        status: 2)
                }
                readers.append(reader)
            }
            var builder = try SymbolTableBuilder(
                config: config, cache: parsed.last("--cache") ?? ".build/gikh/symbolgraphs",
                buildDirectories: built.compactMap { $0 }, interfaces: parsed.all("--interface"))
            var table = try builder.initialTable()
            var projects: [(label: String, occurrences: [IndexOccurrence], excluded: Set<String>)] = []
            for (index, project) in parsed.operands.enumerated() {
                let reader = readers[index]
                let all = try occurrences(reader, root: project)
                let excluded = IndexResolution.projectUSRs(in: all, isProjectFile: isProjectFile)
                let modules = Set(all.filter { isProjectFile($0.file) }.map(\.module))
                try builder.extendOnDemand(
                    &table, occurrences: all, isProjectFile: isProjectFile, excluded: excluded, projectModules: modules)
                projects.append((lastComponent(project), all, excluded))
            }
            for project in projects {
                let symbols = IndexResolution.resolve(
                    occurrences: project.occurrences, isProjectFile: isProjectFile, excludedUSRs: project.excluded,
                    table: table, config: config)
                reports.append(
                    ScanReport.build(
                        label: project.label, resolution: SymbolResolution(precision: .index, symbols: symbols),
                        dictionaries: dictionaries))
            }
        }
        let report = reports.count == 1 ? reports[0] : ScanReport.merge(reports)
        switch format {
        case .table: stdout(report.tableText)
        case .yaml: stdout(report.yamlText(selection: selection))
        case .diff: stdout(report.diffText(selection: selection, selectionLabel: selectionPath))
        }
        return 0
    } catch {
        if error.status == 64 { return usageError(error.message) }
        stderrLine("gikh: " + error.message)
        return error.status
    }
}

private func locate(_ directory: String) throws(ToolFailure) -> IndexStoreReader {
    do {
        return try IndexStoreReader.locate(in: absoluteURL(directory).path)
    } catch {
        throw ToolFailure(message: describe(error).replacingOccurrences(of: absoluteURL(directory).path, with: directory), status: 2)
    }
}

private func occurrences(_ reader: IndexStoreReader, root: String) throws(ToolFailure) -> [IndexOccurrence] {
    do {
        return try reader.occurrences(root: absoluteURL(root).path)
    } catch {
        throw ToolFailure(message: describe(error), status: 2)
    }
}

private func unitFiles(_ reader: IndexStoreReader, root: String) throws(ToolFailure) -> Set<String> {
    do {
        return try reader.unitFiles(root: absoluteURL(root).path)
    } catch {
        throw ToolFailure(message: describe(error), status: 2)
    }
}

/// The end of both "incomplete index store" messages (TL §3.2.4).
private let incompleteStoreAdvice =
    " (the store needs a unit for every source file: index with a build, or with swiftc -c; "
    + "one swiftc -typecheck over several files records only the last)"

/// `Package.swift` and `Package@swift-<version>.swift`: SwiftPM manifests, which a build never
/// compiles into the program (and so never index), are not scanned (implementation choice).
private func isPackageManifest(_ name: String) -> Bool {
    name == "Package.swift" || (name.hasPrefix("Package@swift-") && name.hasSuffix(".swift"))
}

/// The paths of the project's `.swift` files (TL §3.4), relative to it and sorted: dot
/// directories, `.xcodeproj` directories and package manifests left out.
private func swiftFiles(in project: String) -> [String] {
    let root = absoluteURL(project).path
    var relatives: [String] = []
    func walk(_ relative: String) {
        let path = relative.isEmpty ? root : root + "/" + relative
        for name in (try? FileManager.default.contentsOfDirectory(atPath: path)) ?? [] where !name.hasPrefix(".") {
            let child = relative.isEmpty ? name : relative + "/" + name
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: root + "/" + child, isDirectory: &isDir) else { continue }
            if isDir.boolValue {
                if !name.hasSuffix(".xcodeproj") { walk(child) }
            } else if name.hasSuffix(".swift"), !isPackageManifest(name) {
                relatives.append(child)
            }
        }
    }
    walk("")
    relatives.sort { $0.unicodeScalars.lexicographicallyPrecedes($1.unicodeScalars) }
    return relatives
}

/// The project's `.swift` files (TL §3.4): project files sorted by path, labelled relative to it.
private func swiftSources(in project: String) throws(ToolFailure) -> [SourceText] {
    let root = absoluteURL(project).path
    var sources: [SourceText] = []
    for relative in swiftFiles(in: project) {
        guard let data = FileManager.default.contents(atPath: root + "/" + relative),
            let text = String(validating: data, as: UTF8.self)
        else { throw ToolFailure(message: "\(project)/\(relative): error: cannot read the file as UTF-8", status: 2) }
        sources.append(SourceText(text: text, file: relative))
    }
    return sources
}

// MARK: - gikh audit (TL §4.5)

/// The `.gikh` path named by a Mode C file's first line `#sourceLocation(file: "<path>", line: 1)`.
private func sourceLocationPath(_ text: String) -> String? {
    let firstLine = text.prefix { $0 != "\n" }
    let prefix = "#sourceLocation(file: \""
    let suffix = "\", line: 1)"
    guard firstLine.hasPrefix(prefix), firstLine.hasSuffix(suffix), firstLine.count > prefix.count + suffix.count else {
        return nil
    }
    var path = String(firstLine.dropFirst(prefix.count).dropLast(suffix.count))
    path = path.replacingOccurrences(of: "\\\"", with: "\"").replacingOccurrences(of: "\\\\", with: "\\")
    return path
}

func auditCommand(_ arguments: [String]) -> Int32 {
    let parsed: ParsedArguments
    switch parse(
        arguments, command: "audit", options: ["--compiled", "--project", "--config", "--manifest", "--macros", "--cache"])
    {
    case .success(let value): parsed = value
    case .failure(let failure): return usageError(failure.message)
    }
    guard parsed.operands.isEmpty else { return usageError("audit: unexpected operand '\(parsed.operands[0])'") }
    guard let compiled = parsed.last("--compiled") else { return usageError("audit needs --compiled <dir holding the Mode C sources and their index store>") }
    let project = parsed.last("--project") ?? "."
    do throws(ToolFailure) {
        let config = try loadConfig(parsed.last("--config") ?? "bibliotek/config.yaml")
        let manifest = try loadManifest(parsed.last("--manifest") ?? "bibliotek/manifest.yaml")
        let macros = try loadMacros(parsed.last("--macros") ?? "bibliotek/macros-and-selectors.yaml")
        let reader = try locate(compiled)
        let compiledRoot = absoluteURL(compiled).path
        // TL §4.2: a Mode C file without a unit would be left out of the report without a word.
        let units = try unitFiles(reader, root: compiled)
        let missing = swiftFiles(in: compiled).filter { file in
            guard !units.contains(file), let data = FileManager.default.contents(atPath: compiledRoot + "/" + file),
                let text = String(validating: data, as: UTF8.self)
            else { return false }
            return sourceLocationPath(text) != nil
        }
        guard missing.isEmpty else {
            throw ToolFailure(
                message: "audit: the index store under \(compiled) is incomplete: no unit for the Mode C file"
                    + (missing.count == 1 ? " " : "s ") + IndexStoreCompleteness.list(missing) + incompleteStoreAdvice,
                status: 2)
        }
        var all = try occurrences(reader, root: compiledRoot)
        let projectPrefixes = IndexStorePaths.prefixes(of: absoluteURL(project).path)
        var modeCFiles: [String: String] = [:]
        var modeCTexts: [String: String] = [:]
        var checked: Set<String> = []
        for occurrence in all where !occurrence.file.hasPrefix("/") && occurrence.file.hasSuffix(".swift") {
            guard checked.insert(occurrence.file).inserted else { continue }
            guard let data = FileManager.default.contents(atPath: compiledRoot + "/" + occurrence.file),
                let text = String(validating: data, as: UTF8.self), let path = sourceLocationPath(text)
            else { continue }
            modeCFiles[occurrence.file] = IndexStorePaths.relative(path, prefixes: projectPrefixes)
            modeCTexts[occurrence.file] = text
        }
        // D-0072 item 3: a report over no Mode C file would say "0 symbols" about nothing.
        guard !modeCFiles.isEmpty else {
            throw ToolFailure(
                message: "audit: no Mode C file (first line #sourceLocation(file: \"…\", line: 1)) among the files the "
                    + "index records inside \(compiled); --compiled must name the directory that holds the Mode C "
                    + "sources, not the build directory or the index store",
                status: 2)
        }
        all = AuditReport.droppingUnspelledInitializers(all, modeCTexts: modeCTexts)
        var builder = try SymbolTableBuilder(
            config: config, cache: parsed.last("--cache") ?? ".build/gikh/symbolgraphs", buildDirectories: [compiled],
            interfaces: [])
        var table = try builder.initialTable()
        let isModeC: (String) -> Bool = { modeCFiles[$0] != nil }
        let excluded = IndexResolution.declaredUSRs(in: all, isProjectFile: isModeC)
            .union(IndexResolution.declaredUSRs(in: all, modules: Set(manifest.modules.map(\.compiled))))
        try builder.extendOnDemand(
            &table, occurrences: all, isProjectFile: isModeC, excluded: excluded,
            projectModules: Set(all.filter { isModeC($0.file) }.map(\.module)))
        let report = AuditReport.build(
            label: lastComponent(project), occurrences: all, modeCFiles: modeCFiles, table: table, config: config,
            manifest: manifest, macros: macros)
        stdout(report.text)
        return report.hasUncovered ? 1 : 0
    } catch {
        stderrLine("gikh: " + error.message)
        return error.status
    }
}

// MARK: - gikh lexicon --add (TL §5.2.3)

/// The texts of the project's sources, for check 3a's macro names (TL §5.2.2): every `.swift`
/// file (Mode A; package manifests left out) and every `.gikh` file (Mode B) under `project`,
/// dot directories and `.xcodeproj` directories skipped, as the syntactic scan walks a project
/// (TL §3.4). A file that cannot be read as UTF-8 is left out.
private func projectSourceTexts(in project: String) -> (modeA: [String], modeB: [String]) {
    let root = absoluteURL(project).path
    var modeA: [String] = []
    var modeB: [String] = []
    func walk(_ directory: String) {
        let names = ((try? FileManager.default.contentsOfDirectory(atPath: directory)) ?? []).sorted {
            $0.unicodeScalars.lexicographicallyPrecedes($1.unicodeScalars)
        }
        for name in names where !name.hasPrefix(".") {
            let path = directory + "/" + name
            var isDirectory: ObjCBool = false
            guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) else { continue }
            if isDirectory.boolValue {
                if !name.hasSuffix(".xcodeproj") { walk(path) }
                continue
            }
            let isSwift = name.hasSuffix(".swift") && !isPackageManifest(name)
            guard isSwift || name.hasSuffix(".gikh"), let data = FileManager.default.contents(atPath: path),
                let text = String(validating: data, as: UTF8.self)
            else { continue }
            if isSwift { modeA.append(text) } else { modeB.append(text) }
        }
    }
    walk(root)
    return (modeA, modeB)
}

func lexiconAddCommand(_ arguments: [String]) -> Int32 {
    let parsed: ParsedArguments
    switch parse(arguments, command: "lexicon --add", options: ["--note", "--project", "--lexicon", "--manifest", "--macros"]) {
    case .success(let value): parsed = value
    case .failure(let failure): return usageError(failure.message)
    }
    guard parsed.operands.count == 2 else { return usageError("lexicon --add takes <english> <yiddish>") }
    func reject(_ message: String, _ status: Int32) -> Int32 {
        stderrLine("gikh: lexicon --add: " + message)
        return status
    }
    var project = parsed.last("--project") ?? "."
    while project.count > 1, project.hasSuffix("/") { project.removeLast() }
    let fileLabel = project == "." ? ProjectDictionary.fileName : project + "/" + ProjectDictionary.fileName
    let fileURL = absoluteURL(project).appendingPathComponent(ProjectDictionary.fileName)
    let lexicon: Lexicon
    let manifest: BibliotekManifest
    let macros: [MacroSelectorDictionary.Entry]
    do throws(ToolFailure) {
        lexicon = try loadLexicon(parsed.last("--lexicon") ?? "lexicon")
        manifest = try loadManifest(parsed.last("--manifest"))
        macros = try loadMacros(parsed.last("--macros"))
    } catch {
        stderrLine("gikh: " + error.message)
        return error.status
    }
    var existing: SourceText?
    if FileManager.default.fileExists(atPath: fileURL.path) {
        guard let data = FileManager.default.contents(atPath: fileURL.path),
            let text = String(validating: data, as: UTF8.self)
        else { return reject("\(fileLabel): cannot read the file as UTF-8", 2) }
        existing = SourceText(text: text, file: fileLabel)
    }
    let others = KeywordTable.compiled.dictionaryEntries + manifest.dictionaryEntries + macros.map(\.entry)
    let text: String
    let addition: ProjectNameAddition
    do throws(LexiconAddRejection) {
        addition = try ProjectNameAddition.parse(
            english: parsed.operands[0], yiddish: parsed.operands[1], note: parsed.last("--note"))
        try ProjectDictionaryEditor.refuseKeywordWord(
            addition, spellings: SpellingTable.compiled, keywords: KeywordTable.compiled)
        // D-0090 item 3: the `#`-keyword rule applies only to a project macro's name. The
        // project's sources are read only when the rule would refuse the name at all.
        do throws(LexiconAddRejection) {
            try ProjectDictionaryEditor.refuseKeywordWord(
                addition, spellings: SpellingTable.compiled, keywords: KeywordTable.compiled, canFollowPound: true)
        } catch {
            let sources = projectSourceTexts(in: project)
            if ProjectDictionaryEditor.namesProjectMacro(
                addition, modeA: sources.modeA, modeB: sources.modeB, spellings: SpellingTable.compiled,
                keywords: KeywordTable.compiled)
            {
                throw error
            }
        }
        text = try ProjectDictionaryEditor.add(
            addition, existing: existing, fileLabel: fileLabel, lexicon: lexicon, otherDictionaries: others)
    } catch {
        return reject(error.message, 1)
    }
    do {
        try Data(text.utf8).write(to: fileURL, options: .atomic)
    } catch {
        return reject("\(fileLabel): cannot write the file", 2)
    }
    print("added \(addition.namespace.path).\(addition.english.text) = \(addition.yiddish.text) to \(fileLabel)")
    return 0
}

// MARK: - gikh lexicon --scan (TL §5.3)

func lexiconScanCommand(_ arguments: [String]) -> Int32 {
    guard !arguments.isEmpty else { return usageError("lexicon --scan needs at least one path") }
    guard let (files, missing) = gikhFiles(arguments, command: "lexicon --scan") else { return 64 }
    var status: Int32 = 0
    for path in missing {
        stderrLine("\(path):1:1: error: no such file or directory")
        status = 2
    }
    var names: [UntranslatedName] = []
    var read = 0
    for file in files {
        guard let text = readText(file.url) else {
            stderrLine("\(file.display):1:1: error: not valid UTF-8")
            status = 2
            continue
        }
        read += 1
        do throws(ModeBError) {
            names += try UntranslatedNameScanner.scan(text, file: file.display, keywords: KeywordTable.compiled)
        } catch {
            stderrLine("\(file.display):\(error.position.line):\(error.position.column): error: \(error.message)")
            status = 2
        }
    }
    var out = names.map { $0.text + "\n" }.joined()
    out += UntranslatedNameScanner.summary(names, fileCount: files.count) + "\n"
    stdout(out)
    if status == 2 { return 2 }
    _ = read
    return names.isEmpty ? 0 : 1
}

// MARK: - gikh lexicon --suggest (TL §5.4.3)

func lexiconSuggestCommand(_ arguments: [String]) -> Int32 {
    let parsed: ParsedArguments
    switch parse(arguments, command: "lexicon --suggest", options: ["--from-scan", "--lexicon", "--common-words", "--manifest"]) {
    case .success(let value): parsed = value
    case .failure(let failure): return usageError(failure.message)
    }
    guard parsed.operands.isEmpty else { return usageError("lexicon --suggest: unexpected operand '\(parsed.operands[0])'") }
    let directory = parsed.last("--lexicon") ?? "lexicon"
    let plan: SuggestionPlan
    let suggestedURL = absoluteURL(directory).appendingPathComponent("suggested.yaml")
    let candidatesURL = absoluteURL(directory).appendingPathComponent("candidates.yaml")
    do throws(ToolFailure) {
        let canonical = try readSource(directory + "/canonical.yaml")
        let suggested = try readSource(directory + "/suggested.yaml")
        let candidates = try readSource(directory + "/candidates.yaml")
        do {
            _ = try Lexicon.load(canonical: canonical, suggested: suggested, candidates: candidates)
        } catch {
            throw ToolFailure(message: describe(error), status: 2)
        }
        let commonPath = parsed.last("--common-words") ?? "lexicon/common-words.yaml"
        let commonSource = try readSource(commonPath)
        let commonWords: CommonWords
        do {
            commonWords = try CommonWords.load(commonSource)
        } catch {
            throw ToolFailure(message: describe(error), status: 2)
        }
        let words: [String]
        if let scan = parsed.last("--from-scan") {
            words = ScanWords.words(inScanYAML: try readSource(scan).text)
        } else {
            let manifest = try loadManifest(parsed.last("--manifest") ?? "bibliotek/manifest.yaml")
            words = manifest.unwrapped.filter { $0.reason == .missingWords }.flatMap(\.words)
        }
        do {
            plan = try LexiconSuggester.plan(
                words: words, canonical: canonical, suggested: suggested, candidates: candidates, commonWords: commonWords)
        } catch {
            throw ToolFailure(message: describe(error), status: 1)
        }
    } catch {
        stderrLine("gikh: lexicon --suggest: " + error.message)
        return error.status
    }
    // Only suggested.yaml and candidates.yaml are ever written (TL §5.4.4).
    do {
        if let text = plan.suggestedText { try Data(text.utf8).write(to: suggestedURL, options: .atomic) }
        if let text = plan.candidatesText { try Data(text.utf8).write(to: candidatesURL, options: .atomic) }
    } catch {
        stderrLine("gikh: lexicon --suggest: cannot write the tier files in \(directory)")
        return 2
    }
    stdout((plan.outcomes.map(\.line) + [plan.summary]).joined(separator: "\n") + "\n")
    return 0
}
