import Foundation
import GikhCore

// `gikh bridge` (docs/bibliotek-generator.md §14). All paths are relative to the repository root,
// the current directory.

let bridgeUsage = """
    usage: gikh bridge --generate [--check] [--sdk <path>]
           gikh bridge --missing-words [--sdk <path>]
           gikh bridge --forms [<dir>]
           gikh bridge --families
           gikh bridge --verify-dictionary
           gikh bridge --lexicon-check
           gikh bridge --coverage
           gikh bridge --diff <old> <new> [--module <name>]
           gikh bridge --package-interface ArgumentParser
    """

private struct BridgeFailure: Error {
    var message: String
}

private func bridgeText(_ path: String) throws -> String {
    guard let text = readText(absoluteURL(path)) else { throw BridgeFailure(message: "cannot read \(path)") }
    return text
}

func describe(_ error: BibliotekError) -> String {
    switch error {
    case .yamlSyntax(let file, let line, let message): return "\(file):\(line.map(String.init) ?? "?"): YAML: \(message)"
    case .malformed(let l, let key, let expected): return "\(l.file):\(l.line): \(key): expected \(expected)"
    case .unknownKey(let l, let key): return "\(l.file):\(l.line): unknown key \(key)"
    case .missingKey(let l, let key): return "\(l.file):\(l.line): missing key \(key)"
    case .unsupportedFormat(let file, let found): return "\(file): unsupported format \(found ?? "(none)")"
    case .invalidValue(let l, let key, let problem): return "\(l.file):\(l.line): \(key): \(problem)"
    case .nameMap(let error): return "name map: \(error)"
    case .moduleInTwoGroups(let module, let first, let second): return "module \(module) is in the groups \(first) and \(second)"
    case .unknownReexport(let group, let reexport): return "group \(group) re-exports \(reexport), which is no other group"
    case .fallbackClassWithoutTask(let c): return "fallback class \(c.rawValue) has no task in bibliotek/config.yaml"
    case .interfaceOutsideGroups(let module): return "the interface of \(module) belongs to no group"
    case .interfaceDoesNotParse(let file, let line): return "\(file):\(line): the interface does not parse"
    case .selectedSymbolNotFound(let ns, let english, let l): return "\(l.file):\(l.line): \(ns.path) \(english.text) is in no interface"
    case .selectedTwice(let ns, let english, let first, let second):
        return "\(second.file):\(second.line): \(ns.path) \(english.text) is selected twice (first at line \(first.line))"
    case .moduleNameUntranslatable(let group, let words): return "the module name \(group) does not translate: \(words.joined(separator: ", "))"
    case .unknownSense(let l, let word, let sense): return "\(l.file):\(l.line): the lexicon has no sense \(sense) of \(word)"
    case .senseForUnusedWord(let l, let word): return "\(l.file):\(l.line): \(word) is not a word of this symbol's name"
    case .collision(let ns, let yiddish, let first, let second):
        return "collision in \(ns.path): \(first.text) and \(second.text) would both be \(yiddish.text)"
    case .notAWrapperForm(let l, let description): return "\(l.file):\(l.line): not a wrapper form: \(description)"
    case .twoYiddishNames(let ns, let english, let first, let second):
        return "\(ns.path) \(english.text) has two Yiddish names, \(first.text) and \(second.text)"
    }
}

private func run(_ executable: String, _ arguments: [String], directory: URL? = nil) throws -> String {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: executable)
    process.arguments = arguments
    if let directory { process.currentDirectoryURL = directory }
    let output = Pipe()
    let errorFile = FileManager.default.temporaryDirectory.appendingPathComponent("gikh-bridge-\(UUID().uuidString).err")
    FileManager.default.createFile(atPath: errorFile.path, contents: nil)
    defer { try? FileManager.default.removeItem(at: errorFile) }
    process.standardOutput = output
    process.standardError = try FileHandle(forWritingTo: errorFile)
    try process.run()
    let outData = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    let errData = (try? Data(contentsOf: errorFile)) ?? Data()
    guard process.terminationStatus == 0 else {
        throw BridgeFailure(
            message: "\(executable) \(arguments.joined(separator: " ")) failed: "
                + (String(data: errData, encoding: .utf8) ?? "").suffix(2000))
    }
    return String(decoding: outData, as: UTF8.self)
}

/// The SDK: `--sdk <path>` or `xcrun --sdk macosx --show-sdk-path` (BG §3.1: never plain
/// `xcrun --show-sdk-path`).
private func sdkPath(_ option: String?) throws -> String {
    if let option { return absoluteURL(option).path }
    return try run("/usr/bin/xcrun", ["--sdk", "macosx", "--show-sdk-path"]).trimmingCharacters(in: .whitespacesAndNewlines)
}

private func sdkVersion(_ sdk: String) throws -> String {
    let data = try Data(contentsOf: URL(fileURLWithPath: sdk).appendingPathComponent("SDKSettings.json"))
    guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any], let version = json["Version"] as? String
    else { throw BridgeFailure(message: "no Version in \(sdk)/SDKSettings.json") }
    return version
}

/// The interface texts of the configuration (BG §3), in configuration order.
private func interfaceTexts(_ config: BibliotekConfig, sdk: String) throws -> [InterfaceText] {
    var result: [InterfaceText] = []
    for location in config.interfaces {
        switch location.source {
        case .sdkSwiftInterface(let path):
            let text = try String(contentsOfFile: sdk + "/" + path, encoding: .utf8)
            result.append(InterfaceText(module: location.module, source: SourceText(text: text, file: path)))
        case .clangSynthesized:
            // A submodule (task 0222) is synthesized alone: with `-include-submodules` the synthesizer prints
            // only the `import` lines of an explicit submodule's children, not its declarations.
            let name = location.submodule.map { location.module + "." + $0 } ?? location.module
            let text = try run("/usr/bin/xcrun", [
                "swift-synthesize-interface", "-module-name", name, "-sdk", sdk,
                "-target", "arm64-apple-macos\(config.deploymentTarget)",
            ] + (location.submodule == nil ? ["-include-submodules"] : []) + [
                "-print-fully-qualified-types",
            ])
            // The label stays `clang:<module>` (W07.1 matches configured items to manifest inputs by it).
            result.append(InterfaceText(module: location.module, source: SourceText(text: text, file: "clang:\(location.module)")))
        case .file(let path):
            result.append(InterfaceText(module: location.module, source: SourceText(text: try bridgeText(path), file: path)))
        }
    }
    return result
}

private struct BridgeInputs {
    var config: BibliotekConfig
    var selection: [SelectedSymbol]
    var lexicon: Lexicon
}

private func loadInputs() throws -> BridgeInputs {
    let config = try BibliotekConfig.load(SourceText(text: try bridgeText("bibliotek/config.yaml"), file: "bibliotek/config.yaml"))
    let selection = try BibliotekSelection.load(
        SourceText(text: try bridgeText("bibliotek/selection.yaml"), file: "bibliotek/selection.yaml"))
    let lexicon = try Lexicon.load(directory: absoluteURL("lexicon"))
    return BridgeInputs(config: config, selection: selection, lexicon: lexicon)
}

/// What `--generate` writes, path → text (paths relative to the repository root).
private func generatedFiles(_ inputs: BridgeInputs, sdk: String) throws -> (files: [(String, String)], summary: String, missing: [BibliotekMissingWord]) {
    let interfaces = try interfaceTexts(inputs.config, sdk: sdk)
    let probes = try BibliotekGenerator.typeProbes(
        interfaces: interfaces, config: inputs.config, selection: inputs.selection, lexicon: inputs.lexicon)
    let corrections = try typeCorrections(probes, config: inputs.config, sdk: sdk)
    let generation = try BibliotekGenerator.generate(
        interfaces: interfaces, config: inputs.config, selection: inputs.selection, lexicon: inputs.lexicon,
        sdkVersion: try sdkVersion(sdk), typeCorrections: corrections)
    let missing = try BibliotekGenerator.missingWords(
        interfaces: interfaces, config: inputs.config, selection: inputs.selection, lexicon: inputs.lexicon)
    let root = "Sources/" + inputs.config.umbrella
    var files: [(String, String)] = generation.files.map { (root + "/" + $0.path, $0.text) }
    let manifestText = generation.manifest.text
    files.append(("bibliotek/manifest.yaml", manifestText))
    let dictionary5 = try bridgeText("bibliotek/macros-and-selectors.yaml")
    files.append((
        "Sources/GikhCore/Generated/CompiledBibliotek.swift",
        BibliotekManifest.compiledSource(manifestText: manifestText, macrosAndSelectorsText: dictionary5)
    ))
    var byReason: [UnwrappedReason: Int] = [:]
    for u in generation.manifest.unwrapped { byReason[u.reason, default: 0] += 1 }
    let reasons = UnwrappedReason.allCases.compactMap { r in byReason[r].map { "\($0) \(r.rawValue)" } }
    let summary = "\(generation.manifest.entries.count) wrapped, \(generation.manifest.unwrapped.count) unwrapped"
        + (reasons.isEmpty ? "" : " (" + reasons.joined(separator: ", ") + ")")
        + "; \(generation.manifest.modules.count) modules, \(interfaces.count) interfaces"
    return (files, summary, missing)
}

/// D-0074 item 5: type-checks every assignment of every probe in one `swiftc -typecheck` run
/// against `sdk` (language mode 5, so isolation never decides), one probe function per line, and
/// returns the corrections. A probe that cannot be formed is reported on standard error and left
/// as synthesized; a probe that no assignment, or more than one other, satisfies stops the run.
///
/// The probe file imports every SDK module of the configuration (the context of a program that
/// imports ביבליאָטעק): the Clang importer types a C `CGFloat` field as `Double` when only
/// Foundation is loaded and as `CGFloat` once CoreGraphics is (`CGPoint.x`, SDK 27.2), so the
/// answer depends on the imports. Underscored modules and SwiftUICore (importable only as SwiftUI)
/// are left out.
private func typeCorrections(_ probes: [BibliotekTypeProbe], config: BibliotekConfig, sdk: String) throws
    -> [BibliotekTypeCorrection]
{
    let deploymentTarget = config.deploymentTarget
    var lines: [String] = []
    var imports: [String] = []
    for location in config.interfaces where !location.module.hasPrefix("_") && location.module != "SwiftUICore" {
        if case .file = location.source { continue }
        if !imports.contains(location.module) { imports.append(location.module) }
    }
    var lineOf: [(probe: Int, assignment: [Int])] = []
    for (index, probe) in probes.enumerated() {
        if let why = probe.notFormable {
            printError("gikh: bridge: type not probed (\(why)): \(probe.input) \(probe.namespace.path) \(probe.english.text): \(probe.type)")
            continue
        }
        guard probe.occurrences <= 8 else {
            throw BridgeFailure(message: "\(probe.namespace.path) \(probe.english.text): \(probe.occurrences) Swift.Double occurrences to probe (at most 8)")
        }
        for module in probe.imports where !imports.contains(module) { imports.append(module) }
        for assignment in probe.assignments {
            guard let line = probe.line(name: "probe\(lineOf.count)", cgfloat: assignment) else { continue }
            lines.append(line)
            lineOf.append((index, assignment))
        }
    }
    guard !lines.isEmpty else { return [] }
    let header = imports.map { "import " + $0 }
    let text = (header + lines).joined(separator: "\n") + "\n"
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent("gikh-bridge-probe-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let file = directory.appendingPathComponent("probe.swift")
    try text.write(to: file, atomically: true, encoding: .utf8)
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
    process.arguments = [
        "swiftc", "-typecheck", "-sdk", sdk, "-target", "arm64-apple-macos\(deploymentTarget)", "-swift-version", "5", file.path,
    ]
    var environment = ProcessInfo.processInfo.environment
    environment["NO_COLOR"] = "1"
    process.environment = environment
    let errorFile = directory.appendingPathComponent("errors.txt")
    FileManager.default.createFile(atPath: errorFile.path, contents: nil)
    process.standardOutput = FileHandle.nullDevice
    process.standardError = try FileHandle(forWritingTo: errorFile)
    try process.run()
    process.waitUntilExit()
    let output = (try? String(contentsOf: errorFile, encoding: .utf8)) ?? ""
    // Errors name the probe file and a line; the import lines must have none.
    var failing: Set<Int> = []
    for line in output.split(separator: "\n") {
        guard line.hasPrefix(file.path + ":") else { continue }
        let rest = line.dropFirst(file.path.count + 1)
        let fields = rest.split(separator: ":", maxSplits: 3)
        guard fields.count >= 3, let number = Int(fields[0]), fields[2].trimmingCharacters(in: .whitespaces) == "error" else { continue }
        let index = number - 1 - header.count
        guard index >= 0, index < lines.count else {
            throw BridgeFailure(message: "the type probe fails outside its probes: \(line)")
        }
        failing.insert(index)
    }
    if process.terminationStatus != 0, failing.isEmpty {
        throw BridgeFailure(message: "swiftc failed on the type probe without an error on a probe line:\n" + output.suffix(2000))
    }
    var corrections: [BibliotekTypeCorrection] = []
    for (index, probe) in probes.enumerated() where probe.notFormable == nil {
        let compiling = lineOf.indices.filter { lineOf[$0].probe == index && !failing.contains($0) }.map { lineOf[$0].assignment }
        switch probe.correction(compiling: compiling) {
        case .success(let correction?): corrections.append(correction)
        case .success(nil): break
        case .failure(let failure): throw BridgeFailure(message: "type probe: " + failure.message)
        }
    }
    printError("gikh: bridge: type probes: \(probes.count) declarations, \(lines.count) probe lines, "
        + "\(corrections.count) corrected: " + corrections.map { "\($0.namespace.path) \($0.english.text)" }.joined(separator: "; "))
    return corrections
}

private func missingWordLine(_ word: BibliotekMissingWord) -> String {
    var line = word.english + "\t" + word.usedBy.joined(separator: "; ")
    if word.ambiguous { line += "\tsenses: " + word.senses.joined(separator: ", ") }
    return line
}

/// Every `.swift` file under `directory`, sorted by path scalars, as (relative path, URL).
private func swiftFiles(under directory: URL) -> [(String, URL)] {
    guard let enumerator = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil) else { return [] }
    var result: [(String, URL)] = []
    let base = directory.standardizedFileURL.path
    for case let url as URL in enumerator where url.pathExtension == "swift" {
        let path = url.standardizedFileURL.path
        let relative = path.hasPrefix(base + "/") ? String(path.dropFirst(base.count + 1)) : path
        result.append((relative, url))
    }
    return result.sorted { $0.0.unicodeScalars.lexicographicallyPrecedes($1.0.unicodeScalars) }
}

/// The front matter of `tasks/<id>-*.md` has `kind = "fallback"`.
private func isFallbackTask(_ id: String) -> Bool {
    guard let names = try? FileManager.default.contentsOfDirectory(atPath: absoluteURL("tasks").path) else { return false }
    for name in names where name.hasPrefix(id + "-") && name.hasSuffix(".md") {
        guard let text = readText(absoluteURL("tasks/" + name)) else { continue }
        if text.split(separator: "\n").contains(where: { $0.trimmingCharacters(in: .whitespaces) == "kind = \"fallback\"" }) {
            return true
        }
    }
    return false
}

func bridgeCommand(_ arguments: [String]) -> Int32 {
    var sdkOption: String?
    var rest: [String] = []
    var i = 0
    while i < arguments.count {
        if arguments[i] == "--sdk", i + 1 < arguments.count {
            sdkOption = arguments[i + 1]
            i += 2
        } else {
            rest.append(arguments[i])
            i += 1
        }
    }
    do {
        switch rest.first {
        case "--generate":
            let check = rest.dropFirst().contains("--check")
            return try generate(check: check, sdk: try sdkPath(sdkOption))
        case "--missing-words":
            let (_, _, missing) = try generatedFilesOrMissing(sdk: try sdkPath(sdkOption))
            for word in missing { print(missingWordLine(word)) }
            return 0
        case "--forms":
            return try forms(rest.count > 1 ? rest[1] : nil)
        case "--families":
            // D-0084 item 4: the incomplete overload families the manifest records.
            let manifest = try BibliotekManifest.load(
                SourceText(text: try bridgeText("bibliotek/manifest.yaml"), file: "bibliotek/manifest.yaml"))
            print(manifest.familiesText, terminator: "")
            return 0
        case "--verify-dictionary":
            return try verifyDictionary()
        case "--lexicon-check":
            return try lexiconCheck()
        case "--coverage":
            return try coverage()
        case "--diff":
            return try diff(Array(rest.dropFirst()), sdkOption: sdkOption)
        case "--package-interface":
            guard rest.count == 2, rest[1] == "ArgumentParser" else {
                fail("--package-interface takes ArgumentParser\n\(bridgeUsage)", status: 64)
            }
            return try packageInterface()
        default:
            fail("bridge needs an option\n\(bridgeUsage)", status: 64)
        }
    } catch let error as BibliotekError {
        printError("gikh: bridge: \(describe(error))")
        return 1
    } catch let error as BridgeFailure {
        printError("gikh: bridge: \(error.message)")
        return 1
    } catch {
        printError("gikh: bridge: \(error)")
        return 1
    }
}

/// `--missing-words` needs no generation to succeed: only reading and selection.
private func generatedFilesOrMissing(sdk: String) throws -> ([(String, String)], String, [BibliotekMissingWord]) {
    let inputs = try loadInputs()
    let interfaces = try interfaceTexts(inputs.config, sdk: sdk)
    let missing = try BibliotekGenerator.missingWords(
        interfaces: interfaces, config: inputs.config, selection: inputs.selection, lexicon: inputs.lexicon)
    return ([], "", missing)
}

private func generate(check: Bool, sdk: String) throws -> Int32 {
    let inputs = try loadInputs()
    let (files, summary, missing) = try generatedFiles(inputs, sdk: sdk)
    let root = absoluteURL("Sources/" + inputs.config.umbrella)
    let generatedPaths = Set(files.map(\.0))
    let stale = swiftFiles(under: root).map { "Sources/" + inputs.config.umbrella + "/" + $0.0 }
        .filter { !generatedPaths.contains($0) }
    if check {
        var differing: [String] = []
        for (path, text) in files where readText(absoluteURL(path)).map({ Array($0.utf8) != Array(text.utf8) }) ?? true {
            differing.append(path)
        }
        for path in differing { print("differs: \(path)") }
        for path in stale { print("not generated: \(path)") }
        if differing.isEmpty && stale.isEmpty {
            print("gikh bridge --generate --check: \(files.count) files identical (\(summary))")
            return 0
        }
        return 1
    }
    for path in stale { try FileManager.default.removeItem(at: absoluteURL(path)) }
    for (path, text) in files { try writeFile(text, to: absoluteURL(path)) }
    print(summary)
    for word in missing { print("missing word: " + missingWordLine(word)) }
    return 0
}

private func umbrellaDirectory() throws -> String {
    let config = try BibliotekConfig.load(SourceText(text: try bridgeText("bibliotek/config.yaml"), file: "bibliotek/config.yaml"))
    return "Sources/" + config.umbrella
}

private func forms(_ directory: String?) throws -> Int32 {
    let dir = try directory ?? umbrellaDirectory()
    var count = 0
    var violations = 0
    let base = absoluteURL(dir)
    var isDirectory: ObjCBool = false
    let list: [(String, URL)]
    if FileManager.default.fileExists(atPath: base.path, isDirectory: &isDirectory), !isDirectory.boolValue {
        list = [(dir, base)]
    } else {
        list = swiftFiles(under: base).map { (dir + "/" + $0.0, $0.1) }
    }
    for (display, url) in list {
        guard let text = readText(url) else { throw BridgeFailure(message: "cannot read \(display)") }
        count += 1
        for v in BibliotekFormCheck.violations(in: SourceText(text: text, file: display)) {
            print("\(v.location.file):\(v.location.line): \(v.kind.rawValue): \(v.excerpt)")
            violations += 1
        }
    }
    if violations == 0 { print("\(count) files: only imports, type aliases and forwarding members") }
    return violations == 0 ? 0 : 1
}

private func verifyDictionary() throws -> Int32 {
    let config = try BibliotekConfig.load(SourceText(text: try bridgeText("bibliotek/config.yaml"), file: "bibliotek/config.yaml"))
    let manifest = try BibliotekManifest.load(
        SourceText(text: try bridgeText("bibliotek/manifest.yaml"), file: "bibliotek/manifest.yaml"))
    let dir = "Sources/" + config.umbrella
    var sources: [SourceText] = []
    for (relative, url) in swiftFiles(under: absoluteURL(dir)) {
        guard let text = readText(url) else { throw BridgeFailure(message: "cannot read \(dir)/\(relative)") }
        sources.append(SourceText(text: text, file: relative))
    }
    // Files in the order the generator writes them (groups in config order, then the umbrella),
    // so module entries come in config order; declaration entries in the manifest's order
    // (namespace, then English signature, by scalars), since one namespace's wrappers can sit in
    // several files (BG §7.4: a declaration goes to the file of the interface it was read from).
    let order = manifest.modules.map(\.yiddish) + [config.umbrella]
    func rank(_ file: String) -> Int {
        let target = String(file.split(separator: "/").first ?? "")
        return order.firstIndex { $0.unicodeScalars.elementsEqual(target.unicodeScalars) } ?? order.count
    }
    sources.sort { rank($0.file) < rank($1.file) }
    let all = try BibliotekDictionary.derive(from: sources, config: config)
    let modules = all.filter { $0.namespace == BibliotekDictionary.moduleNamespace }
    let members = all.filter { $0.namespace != BibliotekDictionary.moduleNamespace }.enumerated().sorted { a, b in
        let x = (a.element.namespace.path, a.element.english.text)
        let y = (b.element.namespace.path, b.element.english.text)
        if !x.0.unicodeScalars.elementsEqual(y.0.unicodeScalars) {
            return x.0.unicodeScalars.lexicographicallyPrecedes(y.0.unicodeScalars)
        }
        if !x.1.unicodeScalars.elementsEqual(y.1.unicodeScalars) {
            return x.1.unicodeScalars.lexicographicallyPrecedes(y.1.unicodeScalars)
        }
        return a.offset < b.offset
    }.map(\.element)
    let derived = modules + members
    let expected = manifest.dictionaryEntries
    func triple(_ e: DictionaryEntry) -> String { "\(e.namespace.path) \(e.english.text) ↔ \(e.yiddish.text)" }
    for index in 0..<max(derived.count, expected.count) {
        let d = index < derived.count ? triple(derived[index]) : "(none)"
        let m = index < expected.count ? triple(expected[index]) : "(none)"
        guard d.unicodeScalars.elementsEqual(m.unicodeScalars) else {
            let at = index < derived.count ? derived[index].location.map { " (\($0.file):\($0.line))" } ?? "" : ""
            print("entry \(index + 1) differs: derived \(d)\(at), manifest \(m)")
            return 1
        }
    }
    do {
        _ = try NameMap(entries: derived)
    } catch {
        print("the derived entries are not a strict map: \(error)")
        return 1
    }
    print("dictionary 2 derived from \(dir) (\(sources.count) files) equals bibliotek/manifest.yaml: \(derived.count) entries")
    return 0
}

private func lexiconCheck() throws -> Int32 {
    let manifest = try BibliotekManifest.load(
        SourceText(text: try bridgeText("bibliotek/manifest.yaml"), file: "bibliotek/manifest.yaml"))
    let dictionary5 = try MacroSelectorDictionary.load(
        SourceText(text: try bridgeText("bibliotek/macros-and-selectors.yaml"), file: "bibliotek/macros-and-selectors.yaml"))
    let lexicon = try Lexicon.load(directory: absoluteURL("lexicon"))
    let entries = manifest.dictionaryEntries + dictionary5.map(\.entry)
    var words: [[Unicode.Scalar]] = []
    var seen: Set<[Unicode.Scalar]> = []
    for entry in entries {
        for word in LexiconCheck.yiddishWords(of: entry.yiddish) where seen.insert(Array(word.unicodeScalars)).inserted {
            words.append(Array(word.unicodeScalars))
        }
    }
    let missing = LexiconCheck.missingWords(in: entries, lexicon: lexicon)
    for word in missing {
        let users = word.usedBy.map { "\($0.namespace.path) \($0.english.text)" }.joined(separator: "; ")
        print("missing: \(word.word)\t\(users)")
    }
    // D-0074 item 1: Mode B is 100% Yiddish; a Latin letter in a name is refused, whatever its origin.
    // The one exception is a label the compiler names itself, `wrappedValue` (D-0111 item 2).
    let latin = entries.filter {
        !LexiconCheck.namesWithLatinLetters(in: [LexiconCheck.withoutCompilerNamedLabels($0)]).isEmpty
    }
    for entry in latin {
        print("latin: \(entry.namespace.path) \(entry.english.text) -> \(entry.yiddish.text)")
    }
    print("\(words.count) distinct Yiddish words checked in \(entries.count) entries of dictionaries 2 and 5; \(missing.count) missing"
        + (latin.isEmpty ? "" : "; \(latin.count) with Latin letters"))
    return missing.isEmpty && latin.isEmpty ? 0 : 1
}

private func coverage() throws -> Int32 {
    let config = try BibliotekConfig.load(SourceText(text: try bridgeText("bibliotek/config.yaml"), file: "bibliotek/config.yaml"))
    let selection = try BibliotekSelection.load(
        SourceText(text: try bridgeText("bibliotek/selection.yaml"), file: "bibliotek/selection.yaml"))
    let manifest = try BibliotekManifest.load(
        SourceText(text: try bridgeText("bibliotek/manifest.yaml"), file: "bibliotek/manifest.yaml"))
    func key(_ n: Namespace, _ s: Signature) -> String { n.path + " " + s.text }
    let entries = Dictionary(manifest.entries.map { (key($0.namespace, $0.english), $0) }, uniquingKeysWith: { a, _ in a })
    let unwrapped = Dictionary(manifest.unwrapped.map { (key($0.namespace, $0.english), $0) }, uniquingKeysWith: { a, _ in a })
    var uncovered: [String] = []
    var counts: [String: Int] = [:]
    func classCovered(_ c: FallbackClass) -> Bool {
        guard let task = config.fallbackTasks[c] else { return false }
        return isFallbackTask(task)
    }
    for symbol in selection {
        let k = key(symbol.namespace, symbol.english)
        if let entry = entries[k] {
            let missing = entry.fallback.filter { !classCovered($0) }
            if missing.isEmpty {
                counts["wrapped", default: 0] += 1
            } else {
                uncovered.append("\(k): wrapped, but the fallback task of \(missing.map(\.rawValue).joined(separator: ", ")) does not exist")
            }
        } else if let u = unwrapped[k] {
            if u.reason == .noRenameNeeded {
                counts["no-rename-needed", default: 0] += 1
            } else if let c = u.fallback, classCovered(c) {
                counts["fallback " + c.rawValue, default: 0] += 1
            } else {
                uncovered.append("\(k): unwrapped (\(u.reason.rawValue)) with no fallback task")
            }
        } else {
            uncovered.append("\(k): not in bibliotek/manifest.yaml")
        }
    }
    for line in uncovered { print("uncovered: \(line)") }
    let summary = counts.keys.sorted().map { "\(counts[$0]!) \($0)" }.joined(separator: ", ")
    print("\(selection.count) selected symbols: \(summary); \(uncovered.count) uncovered")
    return uncovered.isEmpty ? 0 : 1
}

private func diff(_ arguments: [String], sdkOption: String?) throws -> Int32 {
    var paths: [String] = []
    var module: String?
    var i = 0
    while i < arguments.count {
        if arguments[i] == "--module", i + 1 < arguments.count {
            module = arguments[i + 1]
            i += 2
        } else {
            paths.append(arguments[i])
            i += 1
        }
    }
    guard paths.count == 2 else { fail("--diff takes <old> <new>\n\(bridgeUsage)", status: 64) }
    let old: [InterfaceText]
    let new: [InterfaceText]
    let config: BibliotekConfig
    if let module {
        let repository = try? BibliotekConfig.load(
            SourceText(text: try bridgeText("bibliotek/config.yaml"), file: "bibliotek/config.yaml"))
        if let repository, repository.group(ofModule: module) != nil {
            config = repository
        } else {
            config = BibliotekConfig(
                groups: [WrapperGroup(english: module, modules: [module], reexports: [])], interfaces: [],
                umbrella: "", deploymentTarget: repository?.deploymentTarget ?? "27.0", fallbackTasks: [:])
        }
        old = [InterfaceText(module: module, source: SourceText(text: try bridgeText(paths[0]), file: paths[0]))]
        new = [InterfaceText(module: module, source: SourceText(text: try bridgeText(paths[1]), file: paths[1]))]
    } else {
        config = try BibliotekConfig.load(SourceText(text: try bridgeText("bibliotek/config.yaml"), file: "bibliotek/config.yaml"))
        old = try interfaceTexts(config, sdk: absoluteURL(paths[0]).path)
        new = try interfaceTexts(config, sdk: absoluteURL(paths[1]).path)
    }
    let result = try InterfaceDiff.diff(old: old, new: new, config: config)
    print(result.text, terminator: "")
    return 0
}

/// Rebuilds `bibliotek/interfaces/ArgumentParser.swiftinterface` from the version pinned in
/// `Package.resolved` (BG §3.3), in `.build/gikh-package-interface/`.
private func packageInterface() throws -> Int32 {
    let version = "1.8.2"
    let scratch = absoluteURL(".build/gikh-package-interface")
    try? FileManager.default.removeItem(at: scratch)
    let package = """
        // swift-tools-version: 6.0
        import PackageDescription

        let package = Package(
            name: "ArgumentParserInterface",
            platforms: [.macOS(.v14)],
            dependencies: [.package(url: "https://github.com/apple/swift-argument-parser.git", exact: "\(version)")],
            targets: [.target(name: "Probe", dependencies: [.product(name: "ArgumentParser", package: "swift-argument-parser")])]
        )

        """
    try writeFile(package, to: scratch.appendingPathComponent("Package.swift"))
    try writeFile("import ArgumentParser\n", to: scratch.appendingPathComponent("Sources/Probe/Probe.swift"))
    _ = try run("/usr/bin/xcrun", [
        "swift", "build", "--package-path", scratch.path, "-Xswiftc", "-enable-library-evolution", "-Xswiftc",
        "-emit-module-interface",
    ])
    guard let found = FileManager.default.enumerator(at: scratch.appendingPathComponent(".build"), includingPropertiesForKeys: nil)?
        .compactMap({ $0 as? URL })
        .first(where: { $0.lastPathComponent == "ArgumentParser.swiftinterface" })
    else { throw BridgeFailure(message: "the build wrote no ArgumentParser.swiftinterface") }
    let text = try String(contentsOf: found, encoding: .utf8)
    try writeFile(
        "// swift-argument-parser \(version)\n" + text, to: absoluteURL("bibliotek/interfaces/ArgumentParser.swiftinterface"))
    print("bibliotek/interfaces/ArgumentParser.swiftinterface: swift-argument-parser \(version)")
    return 0
}

/// `gikh implicit-imports <output.swift> [--if-importable] [--manifest <file>] [<file.gikh|dir>...]`
/// (docs/bibliotek-generator.md §16.1 item 3, §16.1a): the file the build plugin adds to a target.
/// It holds the `@_exported import` of the Swift group's wrapper and, for the `.gikh` files given,
/// the anchors of the wrapper modules they import (D-0122). The first argument that is no option is
/// the output. The file is written only when its text changes.
func implicitImportsCommand(_ arguments: [String]) -> Int32 {
    var output: String?
    var paths: [String] = []
    var ifImportable = false
    var manifestPath: String?
    var i = 0
    while i < arguments.count {
        let argument = arguments[i]
        switch argument {
        case "--if-importable":
            ifImportable = true
            i += 1
        case "--manifest":
            guard i + 1 < arguments.count else { fail("implicit-imports: --manifest needs a value\n\(usage)", status: 64) }
            guard manifestPath == nil else { fail("implicit-imports takes one --manifest\n\(usage)", status: 64) }
            manifestPath = arguments[i + 1]
            i += 2
        default:
            if argument.hasPrefix("-") { fail("implicit-imports: unknown option '\(argument)'\n\(usage)", status: 64) }
            if output == nil { output = argument } else { paths.append(argument) }
            i += 1
        }
    }
    guard let output else {
        fail("implicit-imports takes <output.swift> [--if-importable] [--manifest <file>] [<file.gikh|dir>...]\n\(usage)", status: 64)
    }
    var manifest = CompiledBibliotek.manifest
    if let manifestPath {
        guard let text = readText(absoluteURL(manifestPath)) else {
            printError("gikh: cannot read \(manifestPath) as UTF-8")
            return 1
        }
        do {
            manifest = try BibliotekManifest.load(SourceText(text: text, file: manifestPath))
        } catch {
            printError("gikh: \(describe(error))")
            return 1
        }
    }
    var sources: [String] = []
    if !paths.isEmpty {
        guard let inputs = gikhInputs(paths, command: "implicit-imports") else { return 1 }
        for input in inputs {
            guard let text = readText(input) else {
                printError("gikh: cannot read \(input.path) as UTF-8")
                return 1
            }
            sources.append(text)
        }
    }
    do {
        try writeFileIfChanged(
            implicitImportsText(manifest: manifest, sources: sources, ifImportable: ifImportable), to: absoluteURL(output))
    } catch {
        printError("gikh: cannot write \(output): \(error.localizedDescription)")
        return 1
    }
    return 0
}

/// The text of the implicit-imports file (docs/bibliotek-generator.md §16.1 item 3, §16.1a) of a
/// target whose Mode B sources are `sources`, written by `gikh implicit-imports` and by
/// `gikh compile` when it links ביבליאטעק.
func implicitImportsText(
    manifest: BibliotekManifest = CompiledBibliotek.manifest, sources: [String] = [], ifImportable: Bool = false
) -> String {
    let imports = sources.flatMap { ImplicitImports.importedModules(modeB: $0, keywords: KeywordTable.compiled) }
    return ImplicitImports.text(manifest: manifest, imports: imports, ifImportable: ifImportable)
}
