import Foundation
import GikhCore

// The commands `gikh fmt`, `gikh verify`, `gikh to-yiddish` (Mode C input; W06 routes the rest), and the build-form
// check of `transpile-for-build` and `compile`. Specification: docs/fmt-and-verify.md
// ("The command line", "The build tools", "gikh verify").

// MARK: Finding .gikh files

/// One file to format or verify: the path as printed, and where it is.
struct GikhFile {
    var display: String
    var url: URL
}

/// The files named by `paths` (§6.5): a `.gikh` file as given; a directory searched recursively
/// for `*.gikh`, skipping `.build` and directories whose name starts with `.`. Sorted by the
/// printed path (Unicode scalar order), each file once. A path that does not exist is returned in
/// `missing`. Nil, after printing the usage error, for an option or a file not ending in `.gikh`.
func gikhFiles(_ paths: [String], command: String) -> (files: [GikhFile], missing: [String])? {
    var files: [GikhFile] = []
    var missing: [String] = []
    for path in paths {
        if path.hasPrefix("-") {
            printError("gikh: \(command): unknown option '\(path)'\n\(usage)")
            return nil
        }
        let url = absoluteURL(path)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            missing.append(path)
            continue
        }
        if isDirectory.boolValue {
            let prefix = path.hasSuffix("/") ? String(path.dropLast()) : path
            collect(directory: url, display: prefix, into: &files)
        } else {
            guard url.pathExtension == "gikh" else {
                printError("gikh: \(command): not a .gikh file: \(path)\n\(usage)")
                return nil
            }
            files.append(GikhFile(display: path, url: url))
        }
    }
    files.sort { $0.display.unicodeScalars.lexicographicallyPrecedes($1.display.unicodeScalars) }
    var seen = Set<[Unicode.Scalar]>()
    files = files.filter { seen.insert(Array($0.display.unicodeScalars)).inserted }
    return (files, missing)
}

private func collect(directory: URL, display: String, into files: inout [GikhFile]) {
    let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
    for name in names {
        let url = directory.appendingPathComponent(name)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else { continue }
        if isDirectory.boolValue {
            if name == ".build" || name.hasPrefix(".") { continue }
            collect(directory: url, display: display + "/" + name, into: &files)
        } else if url.pathExtension == "gikh" {
            files.append(GikhFile(display: display + "/" + name, url: url))
        }
    }
}

/// The file's text, or nil if it cannot be read or is not valid UTF-8.
func readText(_ url: URL) -> String? {
    guard let data = FileManager.default.contents(atPath: url.path) else { return nil }
    return String(validating: data, as: UTF8.self)
}

// MARK: gikh fmt

/// `gikh fmt <path>...` and `gikh fmt -`. Returns the exit status (0, 1, or 64 for usage).
func fmtCommand(_ arguments: [String]) -> Int32 {
    guard !arguments.isEmpty else {
        printError("gikh: fmt takes <path>... or -\n\(usage)")
        return 64
    }
    if arguments == ["-"] { return fmtStandardInput() }
    guard let (files, missing) = gikhFiles(arguments, command: "fmt") else { return 64 }
    var failed = !missing.isEmpty
    for path in missing {
        printError("\(path):1:1: error: no such file or directory")
    }
    // Every file is formatted before any is written: the files of one call are one program for
    // the rule that fmt never joins two names (D-0158 item 2, D-0160 item 3).
    var results: [(file: GikhFile, text: String, result: FormattedModeB)] = []
    for file in files {
        guard let text = readText(file.url) else {
            printError("\(file.display):1:1: error: not valid UTF-8")
            failed = true
            continue
        }
        do {
            results.append(
                (file, text, try ModeBFormatter.format(text, spellings: SpellingTable.compiled, keywords: KeywordTable.compiled)))
        } catch {
            printError("\(file.display):\(error.position.line):\(error.position.column): error: \(error.message)")
            failed = true
        }
    }
    // Two spellings that come out alike are two names somewhere in these files: both places are
    // said and no file of the call is written.
    let joined = ModeBFormatter.joinedNames(in: results.map { (file: $0.file.display, result: $0.result) })
    if !joined.isEmpty {
        for group in joined {
            for place in group.places {
                printError(
                    "\(place.file ?? ""):\(place.position.line):\(place.position.column): error: \(group.message(at: place))")
            }
        }
        if results.count > 1 {
            printError("gikh: fmt: no file was changed: the files of one call are formatted together or not at all")
        }
        return 1
    }
    for (file, text, result) in results {
        printKeywordVariants(result, path: file.display)
        let formatted = result.text
        // Only a file whose bytes change is written.
        if Array(formatted.utf8) == Array(text.utf8) { continue }
        do {
            try Data(formatted.utf8).write(to: file.url, options: .atomic)
        } catch {
            printError("\(file.display):1:1: error: cannot write the file: \(error.localizedDescription)")
            failed = true
        }
    }
    return failed ? 1 : 0
}

/// `gikh fmt -`: standard input to standard output, for editors' format-on-save.
private func fmtStandardInput() -> Int32 {
    let data = FileHandle.standardInput.readDataToEndOfFile()
    guard let text = String(validating: data, as: UTF8.self) else {
        printError("<stdin>:1:1: error: not valid UTF-8")
        return 1
    }
    do {
        let result = try ModeBFormatter.format(
            text, spellings: SpellingTable.compiled, keywords: KeywordTable.compiled)
        // D-0158 item 2: nothing is written to standard output.
        if printJoinedNames(result.joinedNames, file: "<stdin>") { return 1 }
        printKeywordVariants(result, path: "<stdin>")
        FileHandle.standardOutput.write(Data(result.text.utf8))
        return 0
    } catch {
        printError("<stdin>:\(error.position.line):\(error.position.column): error: \(error.message)")
        return 1
    }
}

/// One warning line on standard error per keyword variant fmt left as written (D-0045,
/// docs/fmt-and-verify.md §10). They do not change the exit status.
private func printKeywordVariants(_ result: FormattedModeB, path: String) {
    // What fmt deleted (D-0146 item 1): one line per invisible character that stood inside a name.
    for removed in result.removed {
        printError("\(path):\(removed.position.line):\(removed.position.column): warning: \(removed.removalMessage)")
    }
    for found in result.keywordVariants {
        printError("\(path):\(found.position.line):\(found.position.column): warning: \(found.message)")
    }
}

// MARK: gikh verify

/// `gikh verify <path>...`. Returns the exit status (0, 1, or 64 for usage).
func verifyCommand(_ arguments: [String]) -> Int32 {
    guard !arguments.isEmpty else {
        printError("gikh: verify takes <path>...\n\(usage)")
        return 64
    }
    guard let (files, missing) = gikhFiles(arguments, command: "verify") else { return 64 }

    // Each problem line with the file it belongs to; the files are listed in path order.
    var lines: [(file: String, line: String)] = []
    for path in missing {
        lines.append((path, "\(path):1:1: no such file or directory"))
    }
    var tables = FallbackTables()
    for file in files {
        guard let text = readText(file.url) else {
            lines.append((file.display, "\(file.display):1:1: not valid UTF-8"))
            continue
        }
        let fallbacks: FallbackTable
        switch tables.table(for: file.url) {
        case .success(let table): fallbacks = table
        case .failure(let failure):
            lines.append((file.display, failure.line))
            continue
        }
        let verifier = Verifier(keywords: KeywordTable.compiled, spellings: SpellingTable.compiled, fallbacks: fallbacks)
        for problem in verifier.verify(text, gikhPath: file.url.path) {
            lines.append((file.display, "\(file.display):\(problem.position.line):\(problem.position.column): \(problem.message)"))
        }
    }

    for entry in lines {
        print(entry.line)
    }
    let total = files.count + missing.count
    if lines.isEmpty {
        print("verified \(total) files: no problems")
        return 0
    }
    let failing = Set(lines.map { Array($0.file.unicodeScalars) }).count
    print("\(lines.count) problems in \(failing) of \(total) files")
    return 1
}

/// The fallback table B→C would use for a file: the built-in table merged with the nearest
/// `gikh-fallbacks.yaml` at or above the file's directory (the plugin's rule, docs/b-to-c.md §9.1).
/// Each fallback file is loaded once.
struct FallbackTables {
    private var loaded: [String: Result<FallbackTable, CommandFailure>] = [:]

    mutating func table(for file: URL) -> Result<FallbackTable, CommandFailure> {
        guard let yaml = nearestFallbackFile(for: file) else {
            return .success((try? FallbackTable.mergedWithBibliotek(FallbackTable.builtIn)) ?? FallbackTable.builtIn)
        }
        if let result = loaded[yaml.path] { return result }
        let result: Result<FallbackTable, CommandFailure>
        if let text = readText(yaml) {
            do {
                result = .success(
                    try FallbackTable.mergedWithBibliotek(
                        try FallbackTable.builtIn.merged(with: try FallbackTable.load(SourceText(text: text, file: yaml.path)))))
            } catch {
                result = .failure(CommandFailure(line: "\(yaml.path):\(Self.line(of: error)):1: cannot load fallback table"))
            }
        } else {
            result = .failure(CommandFailure(line: "\(yaml.path):1:1: cannot load fallback table"))
        }
        loaded[yaml.path] = result
        return result
    }

    private static func line(of error: FallbackTableError) -> Int {
        switch error {
        case .invalidValue(let location, _): return location.line
        case .duplicate(_, let second): return second.location?.line ?? 1
        case .file(.yamlSyntax(_, let line, _)): return line ?? 1
        case .file: return 1
        }
    }

    private func nearestFallbackFile(for file: URL) -> URL? {
        var directory = file.deletingLastPathComponent().standardizedFileURL
        while true {
            let candidate = directory.appendingPathComponent(FallbackTable.projectFileName)
            if FileManager.default.fileExists(atPath: candidate.path) { return candidate }
            let parent = directory.deletingLastPathComponent()
            if parent.path == directory.path { return nil }
            directory = parent
        }
    }
}

// MARK: gikh to-yiddish

/// `gikh to-yiddish <path>...`: Mode C (with its `.gikhmap`) by C→B, and every other input by
/// `toYiddishFromModeA` (W06, TranspileCommands.swift), which routes by mode (docs/a-to-b.md §8.2).
/// A single Mode C file with no options keeps W05's behaviour exactly: Mode B on standard output.
func toYiddishCommand(_ arguments: [String]) -> Int32 {
    guard arguments.count == 1, !arguments[0].hasPrefix("-") else { return toYiddishFromModeA(arguments) }
    let input = absoluteURL(arguments[0])
    let map = input.deletingLastPathComponent().appendingPathComponent(SourceMap.fileName(forSwiftFile: input.lastPathComponent))
    guard let text = readText(input),
        SourceMode.detect(path: input.path, text: text, mapExists: FileManager.default.fileExists(atPath: map.path)) == .modeC
    else { return toYiddishFromModeA(arguments) }
    switch modeCToModeB(text, input: input) {
    case .success(let modeB):
        FileHandle.standardOutput.write(Data(modeB.utf8))
        return 0
    case .failure(let failure):
        printError(failure.line)
        return 1
    }
}

/// C→B of the Mode C file `input` (text `text`) with the `.gikhmap` next to it.
func modeCToModeB(_ text: String, input: URL) -> Result<String, CommandFailure> {
    let map = input.deletingLastPathComponent().appendingPathComponent(SourceMap.fileName(forSwiftFile: input.lastPathComponent))
    guard let mapText = readText(map) else {
        return .failure(CommandFailure(line: "gikh: cannot read \(map.path) as UTF-8"))
    }
    let sourceMap: SourceMap
    do {
        sourceMap = try SourceMap.parse(mapText)
    } catch {
        switch error {
        case .malformed(let line): return .failure(CommandFailure(line: "gikh: \(map.path):\(line): malformed source map"))
        }
    }
    do {
        return .success(try CToB.transpile(text, sourceMap: sourceMap, keywords: KeywordTable.compiled))
    } catch {
        let reason: String
        switch error {
        case .headerMismatch: reason = "the first line is not the #sourceLocation header of \(map.lastPathComponent)"
        case .slashes(let lexerError): reason = lexerError.message
        case .sourceMapMismatch(let entry):
            reason = "the source map does not match the Mode C text at \(entry.swiftLine):\(entry.swiftColumn)"
        }
        return .failure(CommandFailure(line: "gikh: \(input.path): \(reason)"))
    }
}

// MARK: The build-form check

/// Called by `transpile-for-build` and `compile` before B→C: if `source` is not in build form,
/// prints `BuildForm.errorLine(input:position:)` (or the lexer error line) to standard error and
/// exits 1 without writing anything.
func requireBuildForm(_ source: String, input: URL) {
    do {
        if let position = try BuildForm.firstDifference(source) {
            printError(BuildForm.errorLine(input: input.path, position: position))
        } else if let word = try BuildForm.firstWordNotInFinalForm(source) {
            // D-0158 item 1: the official form of a word ends in its final letter.
            printError(BuildForm.errorLine(input: input.path, word: word))
        } else {
            return
        }
    } catch {
        // The lexer's error, worded as B→C reports it (docs/b-to-c.md §8.1).
        let failure = BToCError.modeB(error)
        printError("\(input.path):\(failure.position.line):\(failure.position.column): error: \(failure.message)")
    }
    exit(1)
}
