import Foundation
import GikhCore

// The build commands (docs/b-to-c.md §8): `transpile-for-build` and `target-facts` (what
// GikhPlugin runs), `compile` (standalone, one or several files) and `fallbacks --check`.

/// A failure already written as the one line to print (docs/b-to-c.md §8.1).
struct CommandFailure: Error {
    var line: String
}

func printError(_ line: String) {
    FileHandle.standardError.write(Data((line + "\n").utf8))
}

// MARK: Shared: B→C of one file

/// The options common to `transpile-for-build` and `compile`.
struct BToCOptions {
    var input: URL
    var fallbackFiles: [URL] = []
    /// What the per-target prepass found (docs/b-to-c.md §4.9); empty: this file alone.
    var targetFacts = TargetFacts.empty
    /// True when ``targetFacts`` are the target's (read from `--target-facts` or computed); false:
    /// the label rule of docs/b-to-c.md §4.18 writes nothing (D-0161 item 2).
    var hasTargetFacts = false
}

/// Reads a facts file written by `gikh target-facts` (docs/b-to-c.md §8.4).
func loadTargetFacts(_ file: URL) -> Result<TargetFacts, CommandFailure> {
    guard let text = readText(file) else {
        return .failure(CommandFailure(line: "\(file.path):1: error: cannot read the target facts as UTF-8"))
    }
    do {
        return .success(try TargetFacts.parse(text))
    } catch {
        guard case .malformed(let line) = error else { return .failure(CommandFailure(line: "\(file.path):1: error: \(error)")) }
        return .failure(
            CommandFailure(
                line: "\(file.path):\(line): error: not a line of a '\(TargetFacts.header)' file; "
                    + "write it with 'gikh target-facts'"))
    }
}

/// The `.gikh` files named by `paths`: a file as given, a directory searched recursively
/// (skipping `.build` and directories whose name starts with `.`), in Unicode scalar order of the
/// path, each once. Nil after printing the error for a path that is neither.
func gikhInputs(_ paths: [String], command: String) -> [URL]? {
    sourceInputs(paths, command: command, extensions: ["gikh"])?.gikh
}

/// The `.gikh` files and, when `extensions` holds `swift`, the plain `.swift` files named by
/// `paths`, collected as ``gikhInputs(_:command:)`` does, each list in Unicode scalar order of
/// the path, each file once. Nil after printing the error for a path that is none of them.
func sourceInputs(_ paths: [String], command: String, extensions: Set<String>) -> (gikh: [URL], swift: [URL])? {
    var result: [URL] = []
    func collect(_ directory: URL) {
        for name in (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? [] {
            let url = directory.appendingPathComponent(name)
            var isDirectory: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else { continue }
            if isDirectory.boolValue {
                if !name.hasPrefix(".") { collect(url) }
            } else if extensions.contains(url.pathExtension) {
                result.append(url)
            }
        }
    }
    for path in paths {
        let url = absoluteURL(path)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            printError("gikh: \(command): no such file or directory: \(path)")
            return nil
        }
        if isDirectory.boolValue {
            collect(url)
        } else if extensions.contains(url.pathExtension) {
            result.append(url)
        } else {
            printError("gikh: not a \(extensions.sorted().map { "." + $0 }.joined(separator: " or ")) file: \(url.path)")
            return nil
        }
    }
    result.sort { $0.path.unicodeScalars.lexicographicallyPrecedes($1.path.unicodeScalars) }
    var seen = Set<[Unicode.Scalar]>()
    result = result.filter { seen.insert(Array($0.path.unicodeScalars)).inserted }
    return (result.filter { $0.pathExtension == "gikh" }, result.filter { $0.pathExtension != "gikh" })
}

/// The prepass over `inputs` (docs/b-to-c.md §4.9), with the fallback table of `fallbackFiles`;
/// the plain Swift files `swiftFiles` of the target give their imports (task 0213).
func scanTargetFacts(_ inputs: [URL], swiftFiles: [URL] = [], fallbackFiles: [URL]) -> Result<TargetFacts, CommandFailure> {
    let fallbacks: FallbackTable
    switch loadFallbacks(fallbackFiles) {
    case .success(let table): fallbacks = table
    case .failure(let failure): return .failure(failure)
    }
    var files: [(path: String, text: String)] = []
    for input in inputs {
        guard let text = readText(input) else {
            return .failure(CommandFailure(line: "gikh: cannot read \(input.path) as UTF-8"))
        }
        files.append((input.path, text))
    }
    var swiftSources: [(path: String, text: String)] = []
    for input in swiftFiles {
        guard let text = readText(input) else {
            return .failure(CommandFailure(line: "gikh: cannot read \(input.path) as UTF-8"))
        }
        swiftSources.append((input.path, text))
    }
    let dictionaries = CompiledBibliotek.modeCDictionaries(keywords: KeywordTable.compiled, fallbacks: fallbacks)
    // One file at a time, so that an error names its file.
    var facts: [(path: String, text: String)] = []
    for file in files {
        do {
            _ = try TargetFacts.scan([file], dictionaries: dictionaries)
            facts.append(file)
        } catch {
            let position = error.position
            return .failure(
                CommandFailure(line: "\(file.path):\(position.line):\(position.column): error: \(error.message)"))
        }
    }
    do {
        return .success(try TargetFacts.scan(facts, swiftFiles: swiftSources, dictionaries: dictionaries))
    } catch {
        return .failure(CommandFailure(line: "gikh: \(error.message)"))
    }
}

/// Built-in table merged with each fallback file in order (docs/b-to-c.md §4.4).
func loadFallbacks(_ files: [URL]) -> Result<FallbackTable, CommandFailure> {
    // The compiled requirement fallbacks of ביבליאטעק first (docs/bibliotek-generator.md §16.1 item
    // 6), then each file; a file may restate a compiled entry.
    var table = FallbackTable.builtIn
    for file in files {
        do {
            table = try table.merged(with: try loadFallbackFile(file).get())
        } catch let failure as CommandFailure {
            return .failure(failure)
        } catch let error as FallbackTableError {
            return .failure(CommandFailure(line: describe(error, file: file.path)))
        } catch {
            return .failure(CommandFailure(line: "\(file.path):1: error: \(error)"))
        }
    }
    do {
        return .success(try FallbackTable.mergedWithBibliotek(table))
    } catch {
        return .failure(CommandFailure(line: "gikh: the compiled fallbacks and the fallback files repeat an entry: \(error)"))
    }
}

func loadFallbackFile(_ file: URL) -> Result<FallbackTable, CommandFailure> {
    guard let data = FileManager.default.contents(atPath: file.path),
        let text = String(data: data, encoding: .utf8)
    else {
        return .failure(CommandFailure(line: "\(file.path):1: error: cannot read the file as UTF-8"))
    }
    do {
        return .success(try FallbackTable.load(SourceText(text: text, file: file.path)))
    } catch {
        return .failure(CommandFailure(line: describe(error, file: file.path)))
    }
}

/// Reads `input` and runs B→C with its absolute standardized path as `gikhPath`.
func modeC(_ options: BToCOptions) -> Result<ModeCFile, CommandFailure> {
    let input = options.input
    guard input.pathExtension == "gikh" else {
        return .failure(CommandFailure(line: "gikh: not a .gikh file: \(input.path)"))
    }
    guard let data = FileManager.default.contents(atPath: input.path) else {
        return .failure(CommandFailure(line: "gikh: cannot read \(input.path)"))
    }
    guard let source = String(validating: data, as: UTF8.self) else {
        return .failure(CommandFailure(line: "gikh: \(input.path) is not valid UTF-8"))
    }
    // Only files in build form are built (docs/fmt-and-verify.md §7); exits on a difference.
    requireBuildForm(source, input: input)
    let fallbacks: FallbackTable
    switch loadFallbacks(options.fallbackFiles) {
    case .success(let table): fallbacks = table
    case .failure(let failure): return .failure(failure)
    }
    var dictionaries = CompiledBibliotek.modeCDictionaries(keywords: KeywordTable.compiled, fallbacks: fallbacks)
    dictionaries.targetFacts = options.targetFacts
    dictionaries.hasTargetFacts = options.hasTargetFacts
    do {
        return .success(try BToC.transpile(source, gikhPath: input.path, dictionaries: dictionaries))
    } catch {
        let position = error.position
        return .failure(
            CommandFailure(line: "\(input.path):\(position.line):\(position.column): error: \(error.message)"))
    }
}

/// Writes `text` to `url`, creating the directory.
func writeFile(_ text: String, to url: URL) throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data(text.utf8).write(to: url, options: .atomic)
}

// MARK: transpile-for-build

/// `gikh transpile-for-build <input.gikh> <output.swift> [--fallbacks <file.yaml>]... [--target-facts <file>]`
func transpileForBuild(_ arguments: [String]) -> Int32 {
    var positional: [String] = []
    var fallbackFiles: [URL] = []
    var factsFile: URL?
    var i = 0
    while i < arguments.count {
        if arguments[i] == "--fallbacks" {
            guard i + 1 < arguments.count else { fail("--fallbacks needs a file\n\(usage)", status: 64) }
            fallbackFiles.append(absoluteURL(arguments[i + 1]))
            i += 2
        } else if arguments[i] == "--target-facts" {
            guard i + 1 < arguments.count else { fail("--target-facts needs a file\n\(usage)", status: 64) }
            guard factsFile == nil else { fail("transpile-for-build takes one --target-facts\n\(usage)", status: 64) }
            factsFile = absoluteURL(arguments[i + 1])
            i += 2
        } else {
            positional.append(arguments[i])
            i += 1
        }
    }
    guard positional.count == 2 else {
        fail(
            "transpile-for-build takes <input.gikh> <output.swift> [--fallbacks <file.yaml>]... [--target-facts <file>]\n\(usage)",
            status: 64)
    }
    var facts = TargetFacts.empty
    if let factsFile {
        switch loadTargetFacts(factsFile) {
        case .success(let loaded): facts = loaded
        case .failure(let failure):
            printError(failure.line)
            return 1
        }
    }
    let output = absoluteURL(positional[1])
    // The reserved stem in any case (D-0067). The tool sees one file; the plugin checks siblings.
    if let problem = GikhBaseNames.problems(inGikhFiles: [absoluteURL(positional[0]).path]).first {
        printError("gikh: \(problem)")
        return 1
    }
    switch modeC(BToCOptions(input: absoluteURL(positional[0]), fallbackFiles: fallbackFiles, targetFacts: facts, hasTargetFacts: factsFile != nil)) {
    case .failure(let failure):
        printError(failure.line)
        return 1
    case .success(let file):
        let map = output.deletingLastPathComponent()
            .appendingPathComponent(SourceMap.fileName(forSwiftFile: output.lastPathComponent))
        do {
            try writeFile(file.sourceMap.serialized(), to: map)
            try writeFile(file.text, to: output)
        } catch {
            printError("gikh: cannot write \(output.path): \(error.localizedDescription)")
            return 1
        }
        return 0
    }
}

// MARK: target-facts

/// The Swift file `gikh target-facts --stamp` writes: the facts as comment lines, so that the file
/// changes exactly when the facts do. The build plugin declares it as the prepass's output and as
/// an input of every per-file command (docs/b-to-c.md §9.1a).
func targetFactsStamp(_ facts: TargetFacts) -> String {
    var text = "// GENERATED by gikh target-facts. Do not edit. The facts of this target:\n"
    for line in facts.text.split(separator: "\n", omittingEmptySubsequences: true) { text += "// " + line + "\n" }
    return text
}

/// Writes `text` to `url` unless the file already holds exactly that, so that a build system sees
/// a change only when there is one.
func writeFileIfChanged(_ text: String, to url: URL) throws {
    if let old = FileManager.default.contents(atPath: url.path), old == Data(text.utf8) { return }
    try writeFile(text, to: url)
}

/// `gikh target-facts <file.gikh|file.swift|dir>... -o <file> [--stamp <file.swift>] [--fallbacks <file.yaml>]...`
/// (docs/b-to-c.md §8.4): the per-target prepass. The `.swift` files of the target give their
/// imports (task 0213, D-0163 item 5).
func targetFactsCommand(_ arguments: [String]) -> Int32 {
    var paths: [String] = []
    var output: String?
    var stamp: String?
    var fallbackFiles: [URL] = []
    var i = 0
    while i < arguments.count {
        let argument = arguments[i]
        switch argument {
        case "-o", "--stamp", "--fallbacks":
            guard i + 1 < arguments.count else { fail("target-facts: \(argument) needs a value\n\(usage)", status: 64) }
            if argument == "-o" {
                guard output == nil else { fail("target-facts takes one -o\n\(usage)", status: 64) }
                output = arguments[i + 1]
            } else if argument == "--stamp" {
                guard stamp == nil else { fail("target-facts takes one --stamp\n\(usage)", status: 64) }
                stamp = arguments[i + 1]
            } else {
                fallbackFiles.append(absoluteURL(arguments[i + 1]))
            }
            i += 2
        default:
            if argument.hasPrefix("-") { fail("target-facts: unknown option '\(argument)'\n\(usage)", status: 64) }
            paths.append(argument)
            i += 1
        }
    }
    guard !paths.isEmpty, let output else {
        fail("target-facts takes <file.gikh|file.swift|dir>... -o <file>\n\(usage)", status: 64)
    }
    guard let inputs = sourceInputs(paths, command: "target-facts", extensions: ["gikh", "swift"]) else { return 1 }
    switch scanTargetFacts(inputs.gikh, swiftFiles: inputs.swift, fallbackFiles: fallbackFiles) {
    case .failure(let failure):
        printError(failure.line)
        return 1
    case .success(let facts):
        do {
            try writeFileIfChanged(facts.text, to: absoluteURL(output))
            if let stamp { try writeFileIfChanged(targetFactsStamp(facts), to: absoluteURL(stamp)) }
        } catch {
            printError("gikh: cannot write \(output): \(error.localizedDescription)")
            return 1
        }
        return 0
    }
}

// MARK: compile

/// The built ביבליאָטעק `gikh compile` links (D-0071): the umbrella module's `.swiftmodule` and
/// static archive in one directory, as `swift build --product ביבליאָטעק` leaves them.
struct BibliotekLibrary {
    /// The directory, as given or as found next to the tool.
    var directory: URL

    /// The umbrella's compiled module name (`ביבליאָטעק`).
    static var module: String { ModuleName.compiled(CompiledBibliotek.manifest.umbrella) }

    /// The first file of the built library missing from `directory`, or nil when the library is
    /// there (D-0080 item 4): the umbrella's `.swiftmodule`, its `lib….a` (an empty archive counts
    /// as missing), then the `.swiftmodule` of every wrapper module the manifest lists.
    static func missingFile(in directory: URL) -> URL? {
        let umbrella = directory.appendingPathComponent(module + ".swiftmodule")
        if !FileManager.default.fileExists(atPath: umbrella.path) { return umbrella }
        let archive = directory.appendingPathComponent("lib" + module + ".a")
        let size = (try? FileManager.default.attributesOfItem(atPath: archive.path)[.size] as? NSNumber)?.intValue ?? 0
        if size == 0 { return archive }
        return CompiledBibliotek.manifest.modules
            .map { directory.appendingPathComponent($0.compiled + ".swiftmodule") }
            .first { !FileManager.default.fileExists(atPath: $0.path) }
    }

    /// The directory of the running `gikh` executable, symlinks resolved.
    static var toolDirectory: URL? {
        guard let executable = Bundle.main.executableURL else { return nil }
        return executable.resolvingSymlinksInPath().deletingLastPathComponent()
    }

    /// The swiftc arguments that link it, placed before the caller's `--` arguments.
    var swiftcArguments: [String] {
        ["-I", directory.path, "-L", directory.path, "-l" + BibliotekLibrary.module]
    }
}

/// `gikh compile <file.gikh|dir>... -o <executable> [--fallbacks <file.yaml>]... [--bibliotek <dir>] [-- <swiftc argument>...]`
///
/// Several files (or a directory of them) are one program: the prepass runs over all of them
/// (docs/b-to-c.md §4.9), each becomes `<stem>.swift`, and top-level code belongs in `main.gikh`.
func compile(_ arguments: [String]) -> Int32 {
    var inputPaths: [String] = []
    var executable: String?
    var bibliotekDirectory: URL?
    var fallbackFiles: [URL] = []
    var swiftcArguments: [String] = []
    var i = 0
    while i < arguments.count {
        let argument = arguments[i]
        switch argument {
        case "--":
            swiftcArguments = Array(arguments[(i + 1)...])
            i = arguments.count
        case "-o", "--fallbacks", "--bibliotek":
            guard i + 1 < arguments.count else { fail("\(argument) needs a value\n\(usage)", status: 64) }
            if argument == "-o" {
                guard executable == nil else { fail("compile takes one -o\n\(usage)", status: 64) }
                executable = arguments[i + 1]
            } else if argument == "--bibliotek" {
                guard bibliotekDirectory == nil else { fail("compile takes one --bibliotek\n\(usage)", status: 64) }
                bibliotekDirectory = absoluteURL(arguments[i + 1])
            } else {
                fallbackFiles.append(absoluteURL(arguments[i + 1]))
            }
            i += 2
        default:
            inputPaths.append(argument)
            i += 1
        }
    }
    guard !inputPaths.isEmpty, let executable else {
        fail("compile takes <file.gikh|dir>... -o <executable>\n\(usage)", status: 64)
    }
    guard let inputs = gikhInputs(inputPaths, command: "compile") else { return 1 }
    guard !inputs.isEmpty else {
        printError("gikh: compile: no .gikh file in \(inputPaths.joined(separator: " "))")
        return 1
    }
    // The name of the file the build plugin generates (docs/bibliotek-generator.md §16.1 item 3),
    // and, for several files, base names that would give one generated file (D-0067).
    let baseNameProblems = GikhBaseNames.problems(inGikhFiles: inputs.map(\.path))
    if !baseNameProblems.isEmpty {
        for problem in baseNameProblems { printError("gikh: \(problem)") }
        return 1
    }

    // ביבליאָטעק (D-0071): from --bibliotek, which must hold it, or else next to the tool if built there.
    let library: BibliotekLibrary?
    var notLinkedNote: String?
    let remedy = "build it with 'swift build --product \(BibliotekLibrary.module)' in the Gikh package"
    if let bibliotekDirectory {
        if let missing = BibliotekLibrary.missingFile(in: bibliotekDirectory) {
            printError(
                "gikh: --bibliotek \(bibliotekDirectory.path): no built \(BibliotekLibrary.module) there "
                    + "(no \(missing.lastPathComponent)); \(remedy) and pass its bin directory "
                    + "('swift build --show-bin-path')")
            return 1
        }
        library = BibliotekLibrary(directory: bibliotekDirectory)
    } else if let tool = BibliotekLibrary.toolDirectory, BibliotekLibrary.missingFile(in: tool) == nil {
        library = BibliotekLibrary(directory: tool)
    } else {
        library = nil
        let place = BibliotekLibrary.toolDirectory.map { " in \($0.path)" } ?? ""
        notLinkedNote =
            "gikh: note: \(BibliotekLibrary.module) is not linked: no built library next to gikh\(place); "
            + "\(remedy), or pass --bibliotek <dir>"
        // An installed gikh (Homebrew) is not in a package's build directory and has no library;
        // say what works there instead (review F6).
        if let tool = BibliotekLibrary.toolDirectory, !tool.path.contains("/.build/") {
            notLinkedNote! +=
                "\ngikh: note: this gikh is not in a Gikh package's build directory (as when installed with "
                + "Homebrew), so 'gikh compile' has no wrapper library here; build programs that use the "
                + "wrapper modules with SwiftPM or Xcode and GikhPlugin instead (docs/install.md §3, §4)"
        }
    }

    // Only files in build form are built; then the prepass over all of them, then each file.
    for input in inputs {
        guard let source = readText(input) else {
            printError("gikh: cannot read \(input.path) as UTF-8")
            return 1
        }
        requireBuildForm(source, input: input)
    }
    let facts: TargetFacts
    switch scanTargetFacts(inputs, fallbackFiles: fallbackFiles) {
    case .failure(let failure):
        printError(failure.line)
        return 1
    case .success(let scanned): facts = scanned
    }
    var files: [(name: String, file: ModeCFile)] = []
    for input in inputs {
        switch modeC(BToCOptions(input: input, fallbackFiles: fallbackFiles, targetFacts: facts, hasTargetFacts: true)) {
        case .failure(let failure):
            printError(failure.line)
            return 1
        case .success(let result):
            // One file is the whole program and may hold top-level code whatever its name.
            let name = inputs.count == 1 ? "main" : input.deletingPathExtension().lastPathComponent
            files.append((name + ".swift", result))
        }
    }

    // Intermediate files go to a private temporary directory, removed on every exit path.
    let temporary = FileManager.default.temporaryDirectory
        .appendingPathComponent("gikh-compile-\(UUID().uuidString)", isDirectory: true)
    defer { try? FileManager.default.removeItem(at: temporary) }
    var swiftFiles: [String] = []
    for (name, file) in files {
        let swiftFile = temporary.appendingPathComponent(name)
        do {
            try writeFile(file.text, to: swiftFile)
        } catch {
            printError("gikh: cannot write \(swiftFile.path): \(error.localizedDescription)")
            return 1
        }
        swiftFiles.append(swiftFile.path)
    }
    // When the library is linked, the implicit stdlib import comes with it (D-0071 item 2), as one
    // more file, so no Mode C line moves.
    var libraryArguments: [String] = []
    if let library {
        let implicitFile = temporary.appendingPathComponent("_GikhImplicitImports.swift")
        do {
            try writeFile(implicitImportsText(sources: inputs.compactMap { readText($0) }), to: implicitFile)
        } catch {
            printError("gikh: cannot write \(implicitFile.path): \(error.localizedDescription)")
            return 1
        }
        libraryArguments = [implicitFile.path] + library.swiftcArguments
    }

    // Linked in the temporary directory and moved to `-o` only on success, creating its directory,
    // so a failed build leaves nothing in the working directory.
    let linked = temporary.appendingPathComponent("executable")
    let swiftc = Process()
    swiftc.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
    swiftc.arguments =
        ["swiftc", "-swift-version", "6", "-diagnostic-style=llvm"] + swiftFiles + ["-o", linked.path]
        + libraryArguments + swiftcArguments
    // In the caller's working directory, so relative paths after `--` mean what the caller wrote
    // (D-0039 item 1); swiftc's own intermediate files go to TMPDIR, not here.
    swiftc.currentDirectoryURL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)
    let pipe = Pipe()
    swiftc.standardOutput = pipe
    swiftc.standardError = pipe
    do {
        try swiftc.run()
    } catch {
        printError("gikh: cannot run swiftc: \(error.localizedDescription)")
        return 1
    }
    let output = pipe.fileHandleForReading.readDataToEndOfFile()
    swiftc.waitUntilExit()

    let rewriter = DiagnosticRewriter(sourceMaps: files.map(\.file.sourceMap), keywords: KeywordTable.compiled)
    let text = String(decoding: output, as: UTF8.self)
    FileHandle.standardError.write(Data(rewriter.rewrite(output: text).utf8))
    guard swiftc.terminationStatus == 0 else {
        if let notLinkedNote { printError(notLinkedNote) }
        return swiftc.terminationStatus
    }
    let destination = absoluteURL(executable)
    do {
        try FileManager.default.createDirectory(
            at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        if FileManager.default.fileExists(atPath: destination.path) {
            try FileManager.default.removeItem(at: destination)
        }
        try FileManager.default.moveItem(at: linked, to: destination)
    } catch {
        printError("gikh: cannot write \(destination.path): \(error.localizedDescription)")
        return 1
    }
    return 0
}

// MARK: fallbacks --check

/// `gikh fallbacks --check <tasks-directory> [<file.yaml>...]` (docs/b-to-c.md §8.3).
func fallbacksCommand(_ arguments: [String]) -> Int32 {
    guard arguments.count >= 2, arguments[0] == "--check" else {
        fail("fallbacks takes --check <tasks-directory> [<file.yaml>...]\n\(usage)", status: 64)
    }
    let tasks = absoluteURL(arguments[1])
    var isDirectory: ObjCBool = false
    guard FileManager.default.fileExists(atPath: tasks.path, isDirectory: &isDirectory), isDirectory.boolValue else {
        print("gikh: \(tasks.path) is not a directory")
        return 1
    }
    var problems = 0
    var checked = 0
    func check(_ table: FallbackTable, label: String) {
        checked += table.entries.count
        for problem in table.taskProblems(tasksDirectory: tasks) {
            problems += 1
            print(describe(problem, label: label))
        }
    }
    check(FallbackTable.builtIn, label: "built-in")
    check(CompiledBibliotek.fallbacks, label: "ביבליאטעק")
    for path in arguments.dropFirst(2) {
        let file = absoluteURL(path)
        switch loadFallbackFile(file) {
        case .success(let table): check(table, label: file.path)
        case .failure(let failure):
            problems += 1
            print(failure.line)
        }
    }
    if problems > 0 { return 1 }
    print("\(checked) fallback entries checked, no problems")
    return 0
}

// MARK: Descriptions

private func describe(_ problem: FallbackTaskProblem, label: String) -> String {
    let entry: FallbackEntry
    let what: String
    switch problem {
    case .noTaskFile(let e):
        entry = e
        what = "no task file \(e.task)-*.md"
    case .severalTaskFiles(let e, let fileNames):
        entry = e
        what = "several task files: " + fileNames.joined(separator: ", ")
    case .notAFallbackTask(let e, let fileName, let kind):
        entry = e
        what = "\(fileName) is not a task of kind fallback (kind: \(kind.map { "\"\($0)\"" } ?? "none"))"
    }
    let place = entry.location.map { "\($0.file):\($0.line)" } ?? label
    return "\(place): error: fallback \(entry.protocolName).\(entry.member) → "
        + "\(entry.englishProtocol).\(entry.englishMember): \(what)"
}

func describe(_ error: FallbackTableError, file: String) -> String {
    switch error {
    case .file(.yamlSyntax(let label, let line, let message)):
        return "\(label):\(line ?? 1): error: YAML syntax: \(message.replacingOccurrences(of: "\n", with: " "))"
    case .file(let error):
        // Every other W02 case this loader throws names a location (unsupportedFormat names line 1).
        return describe(error)
    case .invalidValue(let location, let key):
        return "\(location): error: '\(key)' has an invalid value (docs/b-to-c.md §4.5)"
    case .duplicate(let first, let second):
        let place = second.location.map { "\($0)" } ?? "\(file):1"
        return "\(place): error: a second \(second.kind.rawValue) fallback for \(second.protocolName).\(second.member)"
            + (first.location.map { "; the first is at \($0)" } ?? "; the first is built in")
    }
}

extension BToCError {
    /// Where the error is in the `.gikh` file.
    var position: TextPosition {
        switch self {
        case .sourceLocationDirective(let position): return position
        case .modeB(let error):
            switch error {
            case .markerInsideToken(_, let position), .forbiddenCharacter(_, let position),
                .unexpectedCharacter(_, let position), .backslashInterpolation(let position),
                .unrepresentableSlashParen(let position), .slashFormsComment(let position):
                return position
            case .unterminatedString(let start), .unterminatedBlockComment(let start), .unterminatedRegex(let start),
                .unterminatedBacktick(let start):
                return start
            }
        }
    }

    var message: String {
        func name(_ scalar: Unicode.Scalar) -> String { "U+" + String(format: "%04X", scalar.value) }
        switch self {
        case .sourceLocationDirective:
            return "#sourceLocation cannot be used in a .gikh file (B→C writes its own; docs/b-to-c.md §1.1)"
        case .modeB(let error):
            switch error {
            case .markerInsideToken(let marker, _):
                return "bidi marker \(name(marker)) inside a token"
            case .forbiddenCharacter(let scalar, _):
                return "invisible character \(name(scalar)) is not allowed in code"
            case .unexpectedCharacter(let scalar, _):
                return "unexpected character \(name(scalar))"
            case .unterminatedString: return "unterminated string literal"
            case .unterminatedBlockComment: return "unterminated block comment"
            case .unterminatedRegex: return "unterminated regex literal"
            case .unterminatedBacktick: return "unterminated backtick"
            case .backslashInterpolation:
                return "Mode B writes an interpolation as /( , not \\("
            case .unrepresentableSlashParen:
                return "/( in string text cannot be written in Mode B"
            case .slashFormsComment:
                return "flipping the slashes of this operator would form a comment delimiter"
            }
        }
    }
}
