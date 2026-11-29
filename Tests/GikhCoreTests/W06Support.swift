// Shared helpers for the W06 tests (A→B, B→A, the project dictionary, the compiler's index).
//
// Design rules (docs/w06-test-plan.md, section 0):
//  * Text is compared byte for byte (`W06.expectBytes`): `Array(a.utf8) == Array(b.utf8)`, with
//    the scalars of both sides printed on failure. Nothing is removed from either side first.
//  * Mode B fixtures (`*.gikh`, `*.gikh.expected`) are stored in the notation (`⟨RLM⟩`, ...) and
//    decoded by `W06.decode`, a copy of the W03/W04 strict decoder (locked support code is not
//    used for it). Mode A fixtures and dictionaries are plain text, read as they are.
//  * Invisible characters are written `\u{...}` (with braces) in Swift, never as four-digit
//    escapes without braces.
//  * The tests never read `lexicon/`, never call `KeywordTable.compiled`, `SpellingTable.compiled`
//    or `CompiledLexicon.lexicon`, and never import swift-syntax.
//  * Every use of the index API (`CompilerIndex.load`, `modeCFiles(forGikhPath:)`) outside
//    W06_3_Index.swift is in `W06.buildIndex` below, so a change of the index types touches only
//    these two files.

import Foundation
import Testing
import GikhCore

struct W06Failure: Error, CustomStringConvertible {
    var description: String
    init(_ description: String) { self.description = description }
}

enum W06 {

    // MARK: Fixtures

    /// `Tests/Fixtures/W06`, located from this file (plan section 0.8).
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/W06")
        .standardizedFileURL

    static func fixtureURL(_ relative: String) -> URL {
        fixturesDirectory.appending(path: relative)
    }

    /// A fixture file read as UTF-8, byte for byte, without any processing. A missing,
    /// unreadable, non-UTF-8 or empty file is a failure.
    static func rawText(_ relative: String) throws -> String {
        let data = try Data(contentsOf: fixtureURL(relative))
        guard !data.isEmpty else { throw W06Failure("fixture \(relative) is empty") }
        guard let text = String(validating: data, as: UTF8.self) else {
            throw W06Failure("fixture \(relative) is not valid UTF-8")
        }
        return text
    }

    /// A Mode B fixture in the notation, decoded.
    static func modeB(_ relative: String) throws -> String {
        do {
            return try decode(try rawText(relative))
        } catch let failure as W06Failure {
            throw W06Failure("\(relative): \(failure.description)")
        }
    }

    // MARK: Decoder (a copy of W03.decode / W04.decode; docs/w06-test-plan.md section 0.1)

    /// Decodes `⟨RLM⟩` U+200F, `⟨RLI⟩` U+2067, `⟨LRI⟩` U+2066, `⟨FSI⟩` U+2068, `⟨PDI⟩` U+2069 and
    /// `⟨U+` four to six uppercase hex digits `⟩`. Everything else is copied unchanged. Strict:
    /// an unknown or malformed escape, a stray or nested bracket, a hex value that is not a
    /// Unicode scalar, or a `⟨` / `⟩` left in the decoded text throws.
    static func decode(_ escaped: String) throws -> String {
        let input = Array(escaped.unicodeScalars)
        var out = String.UnicodeScalarView()
        var i = 0
        while i < input.count {
            let s = input[i]
            if s.value == 0x27E9 { throw W06Failure("unmatched closing bracket at scalar \(i)") }
            guard s.value == 0x27E8 else {
                out.append(s)
                i += 1
                continue
            }
            var j = i + 1
            while j < input.count, input[j].value != 0x27E9, input[j].value != 0x27E8 { j += 1 }
            guard j < input.count, input[j].value == 0x27E9 else {
                throw W06Failure("unterminated or nested opening bracket at scalar \(i)")
            }
            let body = input[(i + 1)..<j]
            guard body.allSatisfy({ $0.value > 0x20 && $0.value < 0x7F }) else {
                throw W06Failure("escape at scalar \(i) is empty or has a non-ASCII or blank scalar")
            }
            let name = String(String.UnicodeScalarView(body))
            let decoded: Unicode.Scalar
            switch name {
            case "RLM": decoded = "\u{200F}"
            case "RLI": decoded = "\u{2067}"
            case "LRI": decoded = "\u{2066}"
            case "FSI": decoded = "\u{2068}"
            case "PDI": decoded = "\u{2069}"
            default:
                guard name.hasPrefix("U+") else { throw W06Failure("unknown escape \(name) at scalar \(i)") }
                let hex = Array(name.unicodeScalars.dropFirst(2))
                guard (4...6).contains(hex.count),
                    hex.allSatisfy({ ("0"..."9").contains($0) || ("A"..."F").contains($0) }),
                    let value = UInt32(String(String.UnicodeScalarView(hex)), radix: 16),
                    let scalar = Unicode.Scalar(value)
                else { throw W06Failure("malformed or invalid scalar escape \(name) at scalar \(i)") }
                decoded = scalar
            }
            out.append(decoded)
            i = j + 1
        }
        if out.contains(where: { $0.value == 0x27E8 || $0.value == 0x27E9 }) {
            throw W06Failure("a bracket is left in the decoded text")
        }
        return String(out)
    }

    // MARK: Tables (plan section 0.3)

    /// L6: the fixture lexicon, labels `canonical.yaml`, `suggested.yaml`, `candidates.yaml`.
    static func lexicon() throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: try rawText("lexicon/canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try rawText("lexicon/suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try rawText("lexicon/candidates.yaml"), file: "candidates.yaml"))
    }

    /// T6: `KeywordTable.generate(from: L6).table`.
    static func keywords() throws -> KeywordTable {
        try KeywordTable.generate(from: try lexicon()).table
    }

    /// S6: `SpellingTable.generate(from: L6)` (empty: L6 has no variants).
    static func spellings() throws -> SpellingTable {
        SpellingTable.generate(from: try lexicon())
    }

    static func entry(_ kind: DictionaryKind, _ namespace: String, _ english: String, _ yiddish: String) throws
        -> DictionaryEntry
    {
        DictionaryEntry(
            dictionary: kind, namespace: Namespace(namespace), english: try Signature(parsing: english),
            yiddish: try Signature(parsing: yiddish), location: nil)
    }

    /// B6: dictionary 2 for the corpus (plan section 1.3), in this order.
    static func bibliotek() throws -> [DictionaryEntry] {
        [
            try entry(.bibliotek, "#module", "Foundation", "״יסוד"),
            try entry(.bibliotek, "Foundation", "URL", "ור״ל"),
            try entry(.bibliotek, "Foundation", "Data", "״דאטן"),
            try entry(.bibliotek, "Swift", "String", "״שטריקל"),
            try entry(.bibliotek, "Swift", "Int", "״גאנץ"),
            try entry(.bibliotek, "Swift", "Bool", "״בול"),
            try entry(.bibliotek, "Foundation.URL", "init(string:)", "(שטריקל:)"),
        ]
    }

    /// M6: dictionary 5 for the corpus.
    static func macrosAndSelectors() throws -> [DictionaryEntry] {
        [try entry(.macrosAndSelectors, "#macro", "Model", "״מאדעל")]
    }

    /// P6: dictionary 3 for the corpus, the sense choices of `senses.swift`.
    static func projectP6() throws -> [DictionaryEntry] {
        [
            try entry(.project, "Shop.Door", "isOpen", "איז־אפן"),
            try entry(.project, "Shop.Door", "open()", "עפענען()"),
        ]
    }

    /// D6(project:).
    static func dictionaries(project: [DictionaryEntry]) throws -> ABDictionaries {
        ABDictionaries(
            keywords: try keywords(), lexicon: try lexicon(), bibliotek: try bibliotek(), project: project,
            macrosAndSelectors: try macrosAndSelectors(), spellings: try spellings())
    }

    // MARK: The corpus (plan sections 1.2, 1.4)

    static let corpusModule = "Shop"
    static let coveredCorpus = ["names", "syntax", "senses", "missing"]
    static let corpus = coveredCorpus + ["rewrites"]

    static func modeA(_ name: String) throws -> String { try rawText("corpus/\(name).swift") }
    static func golden(_ name: String) throws -> String { try modeB("corpus/\(name).gikh.expected") }

    /// A→B of corpus file `name` with `module: "Shop"` and `D6(project: P6)`.
    static func aToB(_ name: String) throws -> AToBResult {
        try AToB.transpile(try modeA(name), module: corpusModule, dictionaries: try dictionaries(project: try projectP6()))
    }

    // MARK: The store (plan section 1.5)

    static let storeModule = "Store"
    static let storeGikhPath = "/fixtures/W06/store/main.gikh"
    static let projectDictionaryFixture = "store/\(ProjectDictionary.fileName).expected"

    /// `entries`: `ProjectDictionary.load` of the store's expected project dictionary, label
    /// `לעקסיקאן.yaml`.
    static func storeEntries() throws -> [DictionaryEntry] {
        try ProjectDictionary.load(
            SourceText(text: try rawText(projectDictionaryFixture), file: ProjectDictionary.fileName)
        ).entries
    }

    /// The two store entries as `AToBResult.projectAdditions` holds them (`location: nil`).
    static func storeAdditions() throws -> [DictionaryEntry] {
        [
            try entry(.project, "Store.Box", "load(from:)", "לאדן(פון:)"),
            try entry(.project, "Store.Crate", "load(of:)", "לאדן(פון:)"),
        ]
    }

    /// The four warnings of B→A of the store's Mode B with no usable index (plan section 5.1 step 2).
    static let storeAmbiguityWarnings = [
        #"main.gikh:19:25: warning: "פון" in "לאדן(פון:)" could be Store.Box.load(from:), Store.Crate.load(of:); wrote "from""#,
        #"main.gikh:20:27: warning: "פון" in "לאדן(פון:)" could be Store.Box.load(from:), Store.Crate.load(of:); wrote "from""#,
        #"main.gikh:21:45: warning: "פון" in "לאדן(פון:)" could be Store.Box.load(from:), Store.Crate.load(of:); wrote "from""#,
        #"main.gikh:21:69: warning: "פון" in "לאדן(פון:)" could be Store.Box.load(from:), Store.Crate.load(of:); wrote "from""#,
    ]

    // MARK: Building an index with swiftc (plan section 4.1 steps 2–4)

    /// A new empty temporary directory, with symlinks resolved (so the paths the compiler records
    /// and the paths the test computes are spelled the same way).
    static func temporaryDirectory(_ label: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "gikh-w06-\(label)-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url.resolvingSymlinksInPath().standardizedFileURL
    }

    struct ProcessResult {
        var status: Int32
        var standardOutput: String
        var standardError: String
    }

    /// Runs `/usr/bin/xcrun` with `arguments` in `directory`, standard output and error to files.
    static func xcrun(_ arguments: [String], in directory: URL) throws -> ProcessResult {
        let outURL = directory.appending(path: "xcrun-\(UUID().uuidString).stdout")
        let errURL = directory.appending(path: "xcrun-\(UUID().uuidString).stderr")
        guard FileManager.default.createFile(atPath: outURL.path, contents: nil),
            FileManager.default.createFile(atPath: errURL.path, contents: nil)
        else { throw W06Failure("cannot create output files in \(directory.path)") }
        let out = try FileHandle(forWritingTo: outURL)
        let err = try FileHandle(forWritingTo: errURL)
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/xcrun")
        process.arguments = arguments
        process.currentDirectoryURL = directory
        process.standardOutput = out
        process.standardError = err
        try process.run()
        process.waitUntilExit()
        try out.close()
        try err.close()
        let stdout = String(decoding: try Data(contentsOf: outURL), as: UTF8.self)
        let stderr = String(decoding: try Data(contentsOf: errURL), as: UTF8.self)
        return ProcessResult(status: process.terminationStatus, standardOutput: stdout, standardError: stderr)
    }

    /// Plan section 4.1 step 2: B→C of `modeB` with gikhPath `/fixtures/W06/store/main.gikh` and
    /// `ModeCDictionaries(keywords: T6, fallbacks: FallbackTable(entries: []))`, written to
    /// `<t>/main.swift`, its map to `<t>/main.gikhmap`, the prelude to `<t>/prelude.swift`.
    static func writeModeC(_ modeB: String, into t: URL) throws -> ModeCFile {
        let c = try BToC.transpile(
            modeB, gikhPath: storeGikhPath,
            dictionaries: ModeCDictionaries(keywords: try keywords(), fallbacks: try FallbackTable(entries: [])))
        try Data(c.text.utf8).write(to: t.appending(path: "main.swift"))
        try Data(c.sourceMap.serialized().utf8).write(to: t.appending(path: "main.gikhmap"))
        try Data(try rawText("store/prelude.swift").utf8).write(to: t.appending(path: "prelude.swift"))
        return c
    }

    struct BuiltIndex {
        var directory: URL
        var modeC: ModeCFile
        var compile: ProcessResult
        var index: CompilerIndex
        /// `index.modeCFiles(forGikhPath: storeGikhPath)`.
        var modeCFiles: [(swiftPath: String, map: SourceMap)]
        var mainSwiftPath: String { directory.appending(path: "main.swift").standardizedFileURL.path }
    }

    /// Plan section 4.1 steps 2–4: Mode C written, `swiftc -index-file` run (exit 0 required),
    /// the store read with `CompilerIndex.load`.
    static func buildIndex(_ modeB: String) throws -> BuiltIndex {
        let t = try temporaryDirectory("index")
        let c = try writeModeC(modeB, into: t)
        let main = t.appending(path: "main.swift").path
        let prelude = t.appending(path: "prelude.swift").path
        let store = t.appending(path: "store").path
        let result = try xcrun(
            [
                "swiftc", "-index-file", "-index-file-path", main, main, prelude, "-parse-as-library",
                "-swift-version", "6", "-module-name", storeModule, "-index-store-path", store,
            ], in: t)
        guard result.status == 0 else {
            throw W06Failure("swiftc -index-file exited \(result.status):\n\(result.standardError)")
        }
        let index = try CompilerIndex.load(storePath: store)
        return BuiltIndex(
            directory: t, modeC: c, compile: result, index: index,
            modeCFiles: index.modeCFiles(forGikhPath: storeGikhPath))
    }

    // MARK: Comparing

    static func hex(_ s: String) -> String {
        s.unicodeScalars.map { "U+" + String($0.value, radix: 16, uppercase: true) }.joined(separator: " ")
    }

    /// A string rendered with its scalars, so two renders are equal only if the scalars are.
    static func fp(_ s: String) -> String { "\u{AB}\(s)\u{BB}<\(hex(s))>" }

    static func sameBytes(_ a: String, _ b: String) -> Bool { Array(a.utf8) == Array(b.utf8) }

    /// Byte-for-byte equality; on failure, the first differing line of both sides with scalars.
    static func expectBytes(
        _ actual: String, _ expected: String, _ context: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        guard !sameBytes(actual, expected) else { return }
        let a = lines(actual)
        let e = lines(expected)
        var detail = "line counts \(a.count) and \(e.count)"
        for k in 0..<max(a.count, e.count) {
            let x = k < a.count ? a[k] : "<none>"
            let y = k < e.count ? e[k] : "<none>"
            if !sameBytes(x, y) {
                detail = "first difference on line \(k + 1):\n  actual:   \(fp(x))\n  expected: \(fp(y))"
                break
            }
        }
        Issue.record("\(context): not byte-identical; \(detail)", sourceLocation: sourceLocation)
    }

    /// Byte-for-byte equality of two lists of lines (warnings), in order.
    static func expectLines(
        _ actual: [String], _ expected: [String], _ context: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        let same = actual.count == expected.count && zip(actual, expected).allSatisfy { sameBytes($0, $1) }
        guard !same else { return }
        Issue.record(
            "\(context):\n  actual (\(actual.count)):\n    \(actual.joined(separator: "\n    "))\n  expected (\(expected.count)):\n    \(expected.joined(separator: "\n    "))",
            sourceLocation: sourceLocation)
    }

    /// The lines of `text` split at `\n` (the line end not included; a final `\n` gives a last
    /// empty element).
    static func lines(_ text: String) -> [String] {
        text.unicodeScalars.split(separator: "\n", omittingEmptySubsequences: false).map {
            String(String.UnicodeScalarView($0))
        }
    }

    /// The scalar offset of the first occurrence of `needle` in `haystack`, or nil.
    static func scalarOffset(of needle: String, in haystack: String) -> Int? {
        let hay = Array(haystack.unicodeScalars)
        let pin = Array(needle.unicodeScalars)
        guard !pin.isEmpty, pin.count <= hay.count else { return nil }
        for i in 0...(hay.count - pin.count) where Array(hay[i..<(i + pin.count)]) == pin {
            return i
        }
        return nil
    }

    static func contains(_ haystack: String, _ needle: String) -> Bool {
        scalarOffset(of: needle, in: haystack) != nil
    }

    // MARK: Fingerprints of W06 values

    static func fp(_ e: DictionaryEntry) -> String {
        "dict\(e.dictionary.rawValue)(ns=\(fp(e.namespace.path)) en=\(fp(e.english.text)) yi=\(fp(e.yiddish.text)) at \(e.location.map { "\($0.file):\($0.line)" } ?? "nil"))"
    }

    static func fp(_ k: ABWarning.Kind) -> String {
        func list(_ xs: [String]) -> String { "[" + xs.map { fp($0) }.joined(separator: ", ") + "]" }
        switch k {
        case .untranslatedWord(let w, let n): return "untranslatedWord(\(fp(w)), \(fp(n)))"
        case .ambiguousWord(let w, let n, let s): return "ambiguousWord(\(fp(w)), \(fp(n)), \(list(s)))"
        case .keywordCollision(let n, let y, let kw): return "keywordCollision(\(fp(n)), \(fp(y)), \(fp(kw)))"
        case .compilationCondition(let n): return "compilationCondition(\(fp(n)))"
        case .dictionaryDisagreement(let n, let c, let w):
            return "dictionaryDisagreement(\(fp(n)), \(list(c)), \(fp(w)))"
        case .bareRegexRewritten: return "bareRegexRewritten"
        case .slashParenRewritten: return "slashParenRewritten"
        case .ambiguousYiddish(let w, let n, let c, let x):
            return "ambiguousYiddish(\(fp(w)), \(fp(n)), \(list(c)), \(fp(x)))"
        case .untranslatedYiddish(let w, let n): return "untranslatedYiddish(\(fp(w)), \(fp(n)))"
        case .indexNotUsable: return "indexNotUsable"
        }
    }

    static func fp(_ e: ProjectDictionaryWriteError) -> String {
        switch e {
        case .cannotAppend: return "cannotAppend"
        case .invalidResult(let g): return "invalidResult(\(g))"
        }
    }

    /// `warnings.map { $0.line(file: file) }` (plan section 0.9).
    static func warningLines(_ warnings: [ABWarning], file: String) -> [String] {
        warnings.map { $0.line(file: file) }
    }
}
