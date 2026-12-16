import Foundation
import GikhCore

// W06: `gikh to-yiddish` (every input that is not a lone Mode C file; FormatCommands.swift keeps
// W05's path for that), `gikh to-english`, `gikh to-hybrid`. Specification: docs/a-to-b.md §8
// (cited as AB). Hand-parsed arguments (D-0015).

// MARK: Options and inputs

private struct TranspileOptions {
    var paths: [String] = []
    var output: String?
    var project: String?
    var module: String?
    var lexicon: String?
    var indexStore: String?
    var fallbacks: [String] = []
    var targetFacts: String?
    var fallbackReport: String?
    var keyPathReport: String?
    var noTargetFacts = false
}

/// Parses the options a command accepts; nil after printing a usage error.
private func parseOptions(_ arguments: [String], command: String, accepts: Set<String>) -> TranspileOptions? {
    var options = TranspileOptions()
    var i = 0
    while i < arguments.count {
        let argument = arguments[i]
        if argument.hasPrefix("-"), argument != "-" {
            guard accepts.contains(argument) else {
                printError("gikh: \(command): unknown option '\(argument)'\n\(usage)")
                return nil
            }
            // The one option without a value (D-0116).
            if argument == "--no-target-facts" {
                options.noTargetFacts = true
                i += 1
                continue
            }
            guard i + 1 < arguments.count else {
                printError("gikh: \(command): \(argument) needs a value\n\(usage)")
                return nil
            }
            let value = arguments[i + 1]
            switch argument {
            case "-o": options.output = value
            case "--project": options.project = value
            case "--module": options.module = value
            case "--lexicon": options.lexicon = value
            case "--index-store": options.indexStore = value
            case "--fallbacks": options.fallbacks.append(value)
            case "--target-facts": options.targetFacts = value
            case "--fallback-report": options.fallbackReport = value
            case "--key-path-report": options.keyPathReport = value
            default: break
            }
            i += 2
        } else {
            options.paths.append(argument)
            i += 1
        }
    }
    guard !options.paths.isEmpty else {
        printError("gikh: \(command) takes <path>...\n\(usage)")
        return nil
    }
    if options.project != nil, options.module == nil {
        printError("gikh: \(command): --project needs --module <English module name>\n\(usage)")
        return nil
    }
    return options
}

/// One input file: the path as printed, where it is, the directory part to keep under `-o`.
private struct InputFile {
    var display: String
    var url: URL
    /// The path relative to the directory given (`Sub/a.swift`), or the file name for a file
    /// given directly.
    var relative: String
}

/// The `*.swift` and `*.gikh` files named by `paths` (AB §8.1): a directory is searched
/// recursively, skipping `.build` and directories whose name starts with `.`; files in Unicode
/// scalar order of the printed path, each once. Missing paths are returned separately.
private func inputFiles(_ paths: [String]) -> (files: [InputFile], missing: [String]) {
    var files: [InputFile] = []
    var missing: [String] = []
    for path in paths {
        let url = absoluteURL(path)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            missing.append(path)
            continue
        }
        if isDirectory.boolValue {
            let prefix = path.hasSuffix("/") ? String(path.dropLast()) : path
            collectSources(directory: url, display: prefix, relative: "", into: &files)
        } else {
            files.append(InputFile(display: path, url: url, relative: url.lastPathComponent))
        }
    }
    files.sort { $0.display.unicodeScalars.lexicographicallyPrecedes($1.display.unicodeScalars) }
    var seen = Set<[Unicode.Scalar]>()
    files = files.filter { seen.insert(Array($0.url.path.unicodeScalars)).inserted }
    return (files, missing)
}

private func collectSources(directory: URL, display: String, relative: String, into files: inout [InputFile]) {
    let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
    for name in names {
        let url = directory.appendingPathComponent(name)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else { continue }
        let path = relative.isEmpty ? name : relative + "/" + name
        if isDirectory.boolValue {
            if name == ".build" || name.hasPrefix(".") { continue }
            collectSources(directory: url, display: display + "/" + name, relative: path, into: &files)
        } else if url.pathExtension == "swift" || url.pathExtension == "gikh" {
            files.append(InputFile(display: display + "/" + name, url: url, relative: path))
        }
    }
}

private func mode(of file: InputFile, text: String) -> SourceMode? {
    let map = file.url.deletingLastPathComponent().appendingPathComponent(
        SourceMap.fileName(forSwiftFile: file.url.lastPathComponent))
    return SourceMode.detect(path: file.url.path, text: text, mapExists: FileManager.default.fileExists(atPath: map.path))
}

/// `<output>/<relative directory>/<stem>.<ext>`.
private func outputURL(for file: InputFile, in directory: String, extension ext: String) -> URL {
    let relative = absoluteURL(directory).appendingPathComponent(file.relative).standardizedFileURL
    return relative.deletingPathExtension().appendingPathExtension(ext)
}

/// The output path as the user wrote it: `<output>/<relative directory>/<stem>.<ext>`.
private func outputDisplay(for file: InputFile, in directory: String, extension ext: String) -> String {
    let base = directory.hasSuffix("/") ? String(directory.dropLast()) : directory
    let relative = (file.relative as NSString).deletingPathExtension + "." + ext
    return base + "/" + relative
}

/// One `<file>:<line>:<column>: warning: <message>` line per keyword variant, as `gikh fmt` prints
/// them (D-0045, D-0051). They do not change the exit status.
private func printKeywordVariants(_ variants: [KeywordVariant], file: String) {
    for found in variants {
        printError("\(file):\(found.position.line):\(found.position.column): warning: \(found.message)")
    }
}

/// One error line per place of each group of names `gikh fmt` would join (D-0158 item 2). True if
/// there was one: the file is then not converted.
func printJoinedNames(_ joined: [JoinedNames], file: String) -> Bool {
    for group in joined {
        for place in group.places {
            printError("\(file):\(place.position.line):\(place.position.column): error: \(group.message(at: place))")
        }
    }
    return !joined.isEmpty
}

/// One warning line per invisible character fmt deleted from inside a name (D-0146 item 1).
private func printRemoved(_ removed: [RemovedMarker], file: String) {
    for found in removed {
        printError("\(file):\(found.position.line):\(found.position.column): warning: \(found.removalMessage)")
    }
}

// MARK: The dictionaries (AB §3.2)

/// What a command needs besides the files: the dictionaries and the project dictionary's text.
private struct Setup {
    var dictionaries: ABDictionaries
    var module: String
    /// `<project>/לעקסיקאן.yaml`, and its text if it exists.
    var projectFile: URL?
    var projectText: String?
}

private func setup(_ options: TranspileOptions) -> Setup? {
    let lexicon: Lexicon
    if let directory = options.lexicon {
        do {
            lexicon = try Lexicon.load(directory: absoluteURL(directory))
        } catch {
            printError(describe(error))
            return nil
        }
        // Two words the compiled spelling table respells into one would become one name in Mode B
        // (D-0054, task 0102): refused before any input is read.
        let merges = LexiconCheck.respellingMerges(in: lexicon, spellings: SpellingTable.compiled)
        for merge in merges {
            printError("\(merge.second.location): error: \(merge.message)")
        }
        if !merges.isEmpty { return nil }
    } else {
        lexicon = CompiledLexicon.lexicon
    }
    // Spellings are always the compiled table, the one `gikh fmt`, `gikh verify` and the build use
    // (AB §3.2), so A→B's output is in their fmt form. B→A compares names in that spelling (the
    // lexicon's words are respelled the same way), so a `--lexicon` whose words are variants of
    // official spellings still round-trips.
    let spellings = SpellingTable.compiled
    var project: [DictionaryEntry] = []
    var projectFile: URL?
    var projectText: String?
    if let directory = options.project {
        warnOnVersionSkew(project: absoluteURL(directory))
        let file = absoluteURL(directory).appendingPathComponent(ProjectDictionary.fileName)
        projectFile = file
        if FileManager.default.fileExists(atPath: file.path) {
            guard let text = readText(file) else {
                printError("\(file.path):1:1: error: cannot read the file as UTF-8")
                return nil
            }
            do {
                project = try ProjectDictionary.load(SourceText(text: text, file: file.path)).entries
            } catch {
                printError(describe(error))
                return nil
            }
            let missing = LexiconCheck.missingWords(in: project, lexicon: lexicon)
            for word in missing {
                let line = word.usedBy.first?.location?.line ?? 1
                printError("\(file.path):\(line):1: error: the word \(word.word) is not in the lexicon")
            }
            if !missing.isEmpty { return nil }
            // D-0144 item 2, D-0160 item 4: a name the dictionary writes like a compound entry of the
            // lexicon reads back as that entry's English word, so Mode B would hold two English
            // names as one Yiddish name. Refused: nothing is converted.
            let clashes = LexiconCheck.namesWrittenLikeCompoundEntries(
                in: project, lexicon: lexicon, spellings: spellings, keywords: KeywordTable.compiled)
            for clash in clashes {
                printError("\(file.path):\(clash.entry.location?.line ?? 1): error: \(clash.message)")
            }
            if !clashes.isEmpty { return nil }
            projectText = text
        }
    }
    // Dictionaries 2 and 5 from the compiled manifest and dictionary 5 (AB §3.2, BG §8.4). They
    // were generated with the compiled lexicon; with `--lexicon` (another vocabulary) they are
    // left out, so names are not written in two vocabularies (implementation choice, W07).
    let compiled = options.lexicon == nil
    let dictionaries = ABDictionaries(
        keywords: KeywordTable.compiled, lexicon: lexicon,
        bibliotek: compiled ? CompiledBibliotek.manifest.dictionaryEntries : [], project: project,
        macrosAndSelectors: compiled ? CompiledBibliotek.macrosAndSelectors.map(\.entry) : [], spellings: spellings)
    return Setup(dictionaries: dictionaries, module: options.module ?? "Main", projectFile: projectFile, projectText: projectText)
}

/// Warns, and only warns, when the project pins a Gikh package version other than this `gikh`'s
/// (docs/release.md §1.4, review F7). The build runs the package's own `gikh`, whose fmt form and
/// lexicon decide what builds; a `gikh` of another version may write files that build differently.
/// Looks at `Package.resolved` in the project directory and in its Xcode projects and workspaces.
private func warnOnVersionSkew(project: URL) {
    let fileManager = FileManager.default
    var candidates = [project.appendingPathComponent("Package.resolved")]
    for name in (try? fileManager.contentsOfDirectory(atPath: project.path)) ?? [] {
        if name.hasSuffix(".xcodeproj") {
            candidates.append(project.appendingPathComponent(name + "/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"))
        } else if name.hasSuffix(".xcworkspace") {
            candidates.append(project.appendingPathComponent(name + "/xcshareddata/swiftpm/Package.resolved"))
        }
    }
    for file in candidates {
        guard let data = fileManager.contents(atPath: file.path),
            let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
            let pins = (json["pins"] ?? (json["object"] as? [String: Any])?["pins"]) as? [[String: Any]]
        else { continue }
        for pin in pins where ((pin["identity"] ?? pin["package"]) as? String)?.lowercased() == "gikh" {
            guard let version = (pin["state"] as? [String: Any])?["version"] as? String,
                version != GikhCore.version
            else { continue }
            printError(
                "gikh: warning: \(file.path) pins the Gikh package \(version), but this gikh is \(GikhCore.version); "
                    + "the build uses the package's own gikh, and the two may disagree on the fmt form or the lexicon. "
                    + "Use gikh \(version), or move the pin to \(GikhCore.version).")
            return
        }
    }
}

private func describe(_ error: ABError, file: String) -> String {
    switch error {
    case .modeB(let lexerError), .slashes(let lexerError):
        return "\(file):\(lexerError.position.line):\(lexerError.position.column): error: \(lexerError.message)"
    case .modeASyntax(let message, let position):
        return "\(file):\(position.line):\(position.column): error: syntax error in Mode A: \(message)"
    }
}

/// Writes or prints one result. Returns false after printing an error.
private func emit(_ text: String, to url: URL?) -> Bool {
    guard let url else {
        FileHandle.standardOutput.write(Data(text.utf8))
        return true
    }
    do {
        try writeFile(text, to: url)
        return true
    } catch {
        printError("gikh: cannot write \(url.path): \(error.localizedDescription)")
        return false
    }
}

// MARK: gikh to-yiddish

/// `gikh to-yiddish <path>... [-o <dir>] [--project <dir>] [--module <name>] [--lexicon <dir>]`
/// for Mode A inputs (AB §8.2). Returns the exit status (0; 1 on any error; 64 for usage).
func toYiddishFromModeA(_ arguments: [String]) -> Int32 {
    guard let options = parseOptions(arguments, command: "to-yiddish", accepts: ["-o", "--project", "--module", "--lexicon"])
    else { return 64 }
    let (files, missing) = inputFiles(options.paths)
    let toStandardOutput = options.output == nil
    if toStandardOutput, files.count + missing.count != 1 || options.paths.count != 1 || absoluteURL(options.paths[0]).hasDirectoryPath(onDisk: true) {
        printError("gikh: to-yiddish: several files or a directory need -o <dir>\n\(usage)")
        return 64
    }
    guard let setup = setup(options) else { return 1 }
    var failed = false
    for path in missing {
        printError("\(path):1:1: error: no such file or directory")
        failed = true
    }
    var additions: [DictionaryEntry] = []
    var namesLeftEnglish = 0
    var untranslated: [String] = []
    var converted = 0
    for file in files {
        guard let text = readText(file.url) else {
            printError("\(file.display):1:1: error: not valid UTF-8")
            failed = true
            continue
        }
        let modeB: String
        switch mode(of: file, text: text) {
        case .modeA:
            do {
                let result = try AToB.transpile(text, module: setup.module, dictionaries: setup.dictionaries)
                for warning in result.warnings { printError(warning.line(file: file.display)) }
                for collision in result.compoundCollisions { printError(collision.line(file: file.display)) }
                // A keyword's variant left in the output (a name kept as written), at its place in
                // the output file, as `gikh fmt` would report it there (D-0051 item 2).
                printKeywordVariants(
                    result.keywordVariants,
                    file: options.output.map { outputDisplay(for: file, in: $0, extension: "gikh") } ?? "<stdout>")
                namesLeftEnglish += Set(
                    result.warnings.filter { warning in
                        switch warning.kind {
                        case .untranslatedWord, .ambiguousWord, .keywordCollision, .compilationCondition: return true
                        default: return false
                        }
                    }.map(\.position.offset) + result.compoundCollisions.map(\.position.offset)
                ).count
                for word in result.untranslatedWords where !untranslated.contains(word) { untranslated.append(word) }
                for entry in result.projectAdditions where !additions.contains(where: {
                    $0.namespace == entry.namespace && $0.english.text == entry.english.text
                }) {
                    additions.append(entry)
                }
                modeB = result.text
            } catch {
                printError(describe(error, file: file.display))
                failed = true
                continue
            }
        case .modeC:
            switch modeCToModeB(text, input: file.url) {
            case .success(let text): modeB = text
            case .failure(let failure):
                printError(failure.line)
                failed = true
                continue
            }
        case .modeB:
            do {
                // What `gikh fmt` writes and prints (D-0051 item 2).
                let formatted = try ModeBFormatter.format(
                    text, spellings: setup.dictionaries.spellings, keywords: setup.dictionaries.keywords)
                if printJoinedNames(formatted.joinedNames, file: file.display) {
                    failed = true
                    continue
                }
                printRemoved(formatted.removed, file: file.display)
                printKeywordVariants(formatted.keywordVariants, file: file.display)
                modeB = formatted.text
            } catch {
                printError("\(file.display):\(error.position.line):\(error.position.column): error: \(error.message)")
                failed = true
                continue
            }
        case nil:
            printError("\(file.display):1:1: error: not a .swift or .gikh file")
            failed = true
            continue
        }
        let url = options.output.map { outputURL(for: file, in: $0, extension: "gikh") }
        if emit(modeB, to: url) { converted += 1 } else { failed = true }
    }

    // Dictionary 3 (AB §5.3).
    if !additions.isEmpty {
        if let projectFile = setup.projectFile {
            do {
                let text = try ProjectDictionary.appending(additions, to: setup.projectText)
                try writeFile(text, to: projectFile)
            } catch let error as ProjectDictionaryWriteError {
                switch error {
                case .cannotAppend:
                    printError(
                        "\(projectFile.path):1:1: error: cannot add entries: 'names' must be the last top-level key and not 'names: []'")
                case .invalidResult(let loadError):
                    printError("\(projectFile.path):1:1: error: the entries to add do not load: \(describe(loadError))")
                }
                failed = true
            } catch {
                printError("gikh: cannot write \(projectFile.path): \(error.localizedDescription)")
                failed = true
            }
        } else {
            for entry in additions {
                printError(
                    "gikh: to-yiddish: warning: needs a project dictionary entry (use --project): namespace \(entry.namespace.path), "
                        + "english \(entry.english.text), yiddish \(entry.yiddish.text)")
            }
            failed = true
        }
    }
    printError(
        "to-yiddish: \(converted) files, \(namesLeftEnglish) names stay English; untranslated words: "
            + (untranslated.isEmpty ? "none" : untranslated.joined(separator: ", ")))
    return failed ? 1 : 0
}

// MARK: gikh to-english

/// `gikh to-english <path>... [-o <dir>] [--project <dir>] [--module <name>] [--lexicon <dir>]
/// [--index-store <dir>]` (AB §8.3). Returns the exit status.
func toEnglishCommand(_ arguments: [String]) -> Int32 {
    guard
        let options = parseOptions(
            arguments, command: "to-english", accepts: ["-o", "--project", "--module", "--lexicon", "--index-store"])
    else { return 64 }
    let (files, missing) = inputFiles(options.paths)
    if options.output == nil, files.count + missing.count != 1 || options.paths.count != 1 || absoluteURL(options.paths[0]).hasDirectoryPath(onDisk: true) {
        printError("gikh: to-english: several files or a directory need -o <dir>\n\(usage)")
        return 64
    }
    guard let setup = setup(options) else { return 1 }
    var index: CompilerIndex?
    if let store = options.indexStore {
        do {
            index = try CompilerIndex.load(storePath: absoluteURL(store).path)
        } catch {
            // D-0070 item 1: an unusable store is one warning per run; the files are then
            // converted without the index, as without the option (AB §6.4).
            switch error {
            case .libraryNotFound(let detail):
                printError("gikh: to-english: warning: cannot load libIndexStore (\(detail)); going on without the index")
            case .storeUnreadable(let path, let message):
                printError("gikh: to-english: warning: cannot read the index store \(path) (\(message)); going on without the index")
            }
            index = nil
        }
    }
    var failed = false
    for path in missing {
        printError("\(path):1:1: error: no such file or directory")
        failed = true
    }
    var ambiguous = 0
    var converted = 0
    for file in files {
        guard let text = readText(file.url) else {
            printError("\(file.display):1:1: error: not valid UTF-8")
            failed = true
            continue
        }
        var modeB = text
        var gikhPath = file.url.path
        switch mode(of: file, text: text) {
        case .modeA:
            if emit(text, to: options.output.map { outputURL(for: file, in: $0, extension: "swift") }) {
                converted += 1
            } else {
                failed = true
            }
            continue
        case .modeC:
            switch modeCToModeB(text, input: file.url) {
            case .success(let text): modeB = text
            case .failure(let failure):
                printError(failure.line)
                failed = true
                continue
            }
            let mapURL = file.url.deletingLastPathComponent().appendingPathComponent(
                SourceMap.fileName(forSwiftFile: file.url.lastPathComponent))
            if let mapText = readText(mapURL), let map = try? SourceMap.parse(mapText) { gikhPath = map.gikhPath }
        case .modeB:
            break
        case nil:
            printError("\(file.display):1:1: error: not a .swift or .gikh file")
            failed = true
            continue
        }
        do {
            let result = try BToA.transpile(
                modeB, gikhPath: gikhPath, module: setup.module, dictionaries: setup.dictionaries, index: index)
            // Two names of the file would be one after formatting (D-0158 item 2): nothing is written.
            if printJoinedNames(result.joinedNames, file: file.display) {
                failed = true
                continue
            }
            // The keyword variants B→A read as names (D-0051 item 3), as `gikh verify` reports them.
            printRemoved(result.removed, file: file.display)
            printKeywordVariants(result.keywordVariants, file: file.display)
            for warning in result.warnings {
                printError(warning.line(file: file.display))
                if case .ambiguousYiddish = warning.kind { ambiguous += 1 }
            }
            if emit(result.text, to: options.output.map { outputURL(for: file, in: $0, extension: "swift") }) {
                converted += 1
            } else {
                failed = true
            }
        } catch {
            printError(describe(error, file: file.display))
            failed = true
        }
    }
    printError("to-english: \(converted) files, \(ambiguous) ambiguous places")
    return failed ? 1 : 0
}

// MARK: gikh to-hybrid

/// `gikh to-hybrid <path>... [-o <dir>] [--fallbacks <file.yaml>]... [--project <dir>] [--module <name>]
/// [--lexicon <dir>] [--target-facts <file> | --no-target-facts] [--fallback-report <file.tsv>]
/// [--key-path-report <file.tsv>]`
/// (AB §8.4; docs/b-to-c.md §8.5). Without either facts option the target facts are computed from
/// the `.gikh` inputs (D-0116). Returns the exit status.
func toHybridCommand(_ arguments: [String]) -> Int32 {
    // docs/tooling.md §6: `gikh to-hybrid <file>` writes the Mode C reader's copy of one file to
    // standard output, without the `#sourceLocation` line (and without a source map).
    if !arguments.contains("-o"), arguments.count == 1, !arguments[0].hasPrefix("-"),
        !absoluteURL(arguments[0]).hasDirectoryPath(onDisk: true)
    {
        return toHybridStandardOutput(arguments[0])
    }
    guard
        let options = parseOptions(
            arguments, command: "to-hybrid",
            accepts: [
                "-o", "--project", "--module", "--lexicon", "--fallbacks", "--target-facts", "--no-target-facts",
                "--fallback-report", "--key-path-report",
            ])
    else { return 64 }
    if options.noTargetFacts, options.targetFacts != nil {
        printError("gikh: to-hybrid: --target-facts and --no-target-facts exclude each other\n\(usage)")
        return 64
    }
    let (files, missing) = inputFiles(options.paths)
    guard let output = options.output else {
        printError("gikh: to-hybrid writes a .swift and a .gikhmap file per input and needs -o <dir>\n\(usage)")
        return 64
    }
    guard let setup = setup(options) else { return 1 }
    let fallbacks: FallbackTable
    switch loadFallbacks(options.fallbacks.map(absoluteURL)) {
    case .success(let table): fallbacks = table
    case .failure(let failure):
        printError(failure.line)
        return 1
    }
    var dictionaries = CompiledBibliotek.modeCDictionaries(keywords: KeywordTable.compiled, fallbacks: fallbacks)
    // Task 0214: the ASCII names of SwiftData models from the project's names table, then the
    // lexicon this command reads names with (docs/b-to-c.md §4.19).
    dictionaries.modelNaming = ModelNaming(
        project: setup.dictionaries.project, module: options.project == nil ? nil : setup.module,
        lexicon: options.lexicon == nil ? .compiled : .given(setup.dictionaries.lexicon))
    if let path = options.targetFacts {
        switch loadTargetFacts(absoluteURL(path)) {
        case .success(let facts):
            dictionaries.targetFacts = facts
            dictionaries.hasTargetFacts = true
        case .failure(let failure):
            printError(failure.line)
            return 1
        }
    }
    var failed = false
    var report: [(path: String, fallbacks: [FallbackUse])] = []
    var keyPathReport: [(path: String, uses: [KeyPathWrapperUse])] = []
    for path in missing {
        printError("\(path):1:1: error: no such file or directory")
        failed = true
    }
    // Every input as B→C sees it, first: a Mode A input after A→B (it is converted, so its
    // declarations are Yiddish in Mode C like those of a `.gikh` file), a Mode C input as it is.
    var inputs: [HybridInput] = []
    for file in files {
        guard let text = readText(file.url) else {
            inputs.append(HybridInput(file: file, kind: .unreadable))
            continue
        }
        switch mode(of: file, text: text) {
        case .modeC:
            inputs.append(HybridInput(file: file, kind: .modeC(text)))
        case .modeA:
            do {
                let result = try AToB.transpile(text, module: setup.module, dictionaries: setup.dictionaries)
                for warning in result.warnings { printError(warning.line(file: file.display)) }
                // The names kept English because of a compound entry, as `to-yiddish` says them
                // (D-0160 item 2).
                for collision in result.compoundCollisions { printError(collision.line(file: file.display)) }
                inputs.append(
                    HybridInput(
                        file: file,
                        kind: .modeB(result.text, gikhPath: outputURL(for: file, in: output, extension: "gikh").path, fromModeA: true)))
            } catch {
                printError(describe(error, file: file.display))
                inputs.append(HybridInput(file: file, kind: .failed))
            }
        case .modeB:
            inputs.append(HybridInput(file: file, kind: .modeB(text, gikhPath: file.url.path, fromModeA: false)))
        case nil:
            inputs.append(HybridInput(file: file, kind: .notSource))
        }
    }
    if options.targetFacts == nil, !options.noTargetFacts {
        // D-0116: the inputs given are one target. Without its facts nothing is written: a
        // conversion with part of them would be wrong without saying so.
        guard let facts = computedTargetFacts(inputs, dictionaries: dictionaries) else { return 1 }
        dictionaries.targetFacts = facts
        dictionaries.hasTargetFacts = true
    }
    for input in inputs {
        let file = input.file
        let swiftURL = outputURL(for: file, in: output, extension: "swift")
        let mapURL = swiftURL.deletingLastPathComponent().appendingPathComponent(
            SourceMap.fileName(forSwiftFile: swiftURL.lastPathComponent))
        let modeB: String
        let gikhPath: String
        switch input.kind {
        case .unreadable:
            printError("\(file.display):1:1: error: not valid UTF-8")
            failed = true
            continue
        case .failed:
            failed = true
            continue
        case .notSource:
            printError("\(file.display):1:1: error: not a .swift or .gikh file")
            failed = true
            continue
        case .modeC(let text):
            let sourceMap = file.url.deletingLastPathComponent().appendingPathComponent(
                SourceMap.fileName(forSwiftFile: file.url.lastPathComponent))
            guard let mapText = readText(sourceMap), emit(text, to: swiftURL), emit(mapText, to: mapURL) else {
                failed = true
                continue
            }
            continue
        case .modeB(let text, let path, _):
            modeB = text
            gikhPath = path
        }
        do {
            let modeC = try BToC.transpile(modeB, gikhPath: gikhPath, dictionaries: dictionaries)
            if !emit(modeC.text, to: swiftURL) || !emit(modeC.sourceMap.serialized(), to: mapURL) { failed = true }
            report.append((gikhPath, modeC.fallbacks))
            keyPathReport.append((gikhPath, modeC.keyPathWrappers))
        } catch {
            printError("\(file.display):\(error.position.line):\(error.position.column): error: \(error.message)")
            failed = true
        }
    }
    // One row per English fallback token of every converted Mode B input (docs/b-to-c.md §4.11).
    if let path = options.fallbackReport, !emit(FallbackReport.render(report), to: absoluteURL(path)) { failed = true }
    if let path = options.keyPathReport, !emit(KeyPathWrapperReport.render(keyPathReport), to: absoluteURL(path)) {
        failed = true
    }
    return failed ? 1 : 0
}

/// One input of `to-hybrid`, read and, for Mode A, converted to Mode B.
private struct HybridInput {
    enum Kind {
        /// Mode B text and the `gikhPath` of its source map; a Mode A input after A→B.
        case modeB(String, gikhPath: String, fromModeA: Bool)
        /// A Mode C input, copied through with its map.
        case modeC(String)
        /// Not UTF-8 (reported in the conversion pass, or by the prepass for a `.gikh` file).
        case unreadable
        /// A→B failed; its error is printed.
        case failed
        /// Neither a `.swift` nor a `.gikh` file.
        case notSource
    }
    var file: InputFile
    var kind: Kind
}

/// The facts of the target the inputs make (docs/b-to-c.md §4.9, §8.5), in Unicode scalar order of
/// their absolute paths: every `.gikh` file, and every Mode A input as A→B wrote it (task 0213,
/// D-0163 item 5: `to-hybrid` converts it, so its declarations and imports are those of a `.gikh`
/// file); a Mode C input gives its imports. For `.gikh` inputs only this is what
/// `gikh target-facts` computes for the same files. Nil after printing one line for every file
/// that cannot be scanned.
private func computedTargetFacts(_ inputs: [HybridInput], dictionaries: ModeCDictionaries) -> TargetFacts? {
    let sorted = inputs.sorted { $0.file.url.path.unicodeScalars.lexicographicallyPrecedes($1.file.url.path.unicodeScalars) }
    var sources: [(path: String, text: String)] = []
    var swiftSources: [(path: String, text: String)] = []
    var failed = false
    for input in sorted {
        let text: String
        switch input.kind {
        case .unreadable:
            // A `.gikh` file the facts cannot see stops the conversion (D-0116).
            guard input.file.url.pathExtension == "gikh" else { continue }
            printError("\(input.file.display):1:1: error: not valid UTF-8")
            failed = true
            continue
        case .modeC(let swift):
            swiftSources.append((input.file.url.path, swift))
            continue
        case .failed, .notSource:
            continue
        case .modeB(let modeB, _, let fromModeA):
            guard fromModeA || input.file.url.pathExtension == "gikh" else { continue }
            text = modeB
        }
        // One file at a time first, so that an error names its file.
        do {
            _ = try TargetFacts.scan([(input.file.url.path, text)], dictionaries: dictionaries)
            sources.append((input.file.url.path, text))
        } catch {
            printError("\(input.file.display):\(error.position.line):\(error.position.column): error: \(error.message)")
            failed = true
        }
    }
    guard !failed else { return nil }
    guard !sources.isEmpty || !swiftSources.isEmpty else { return .empty }
    do {
        return try TargetFacts.scan(sources, swiftFiles: swiftSources, dictionaries: dictionaries)
    } catch {
        printError("gikh: to-hybrid: \(error.message)")
        return nil
    }
}

private func toHybridStandardOutput(_ path: String) -> Int32 {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent("gikh-to-hybrid-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: directory) }
    let status = toHybridCommand([path, "-o", directory.path])
    guard status == 0 else { return status }
    guard let enumerator = FileManager.default.enumerator(atPath: directory.path) else { return 1 }
    while let relative = enumerator.nextObject() as? String {
        guard relative.hasSuffix(".swift"), let text = readText(directory.appendingPathComponent(relative)) else { continue }
        let body = text.firstIndex(of: "\n").map { String(text[text.index(after: $0)...]) } ?? ""
        FileHandle.standardOutput.write(Data(body.utf8))
        return 0
    }
    printError("gikh: to-hybrid: no output was written for \(path)")
    return 1
}

extension URL {
    /// True if the file at this URL exists and is a directory.
    fileprivate func hasDirectoryPath(onDisk: Bool) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) && isDirectory.boolValue
    }
}
