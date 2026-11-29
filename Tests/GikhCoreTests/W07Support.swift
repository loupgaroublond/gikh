// Shared helpers for the locked W07 tests (the ביבליאטעק generator, its files, dictionaries 2 and 5,
// the form check and the SDK diff).
//
// Design rules (docs/w07-test-plan.md, section 0):
//  * Yiddish text is never compared with `String ==`. Strings are compared by their scalars
//    (`expectScalars`, from W02Support.swift) or through fingerprints (`fp`), which render every
//    string together with its scalars in hex, so two renders are equal only if the scalars are.
//    Whole generated files and manifest texts are compared as UTF-8 bytes (`expectW07Bytes`).
//  * Fixtures live under Tests/Fixtures/W07 and are read as UTF-8 with no processing. They
//    contain Hebrew letters, ״ (U+05F4) and ־ (U+05BE) only. Invisible and pointed characters
//    are written `\u{...}` in Swift and `"\U0000XXXX"` in YAML; four-digit escapes without
//    braces are never used (the agent file tools turn them into the literal character).
//  * The tests never read `lexicon/`, `bibliotek/`, `tasks/` or the SDK, and run no subprocess.
//
// `scalars`, `str`, `hexScalars`, `expectScalars`, `Loc` and `fp(_:)` for strings, locations,
// signatures, dictionary entries, `GikhError` and `MissingWord` come from W02Support.swift (locked).

import Foundation
import Testing
import GikhCore

// MARK: - Failures of the test helpers themselves

struct W07Failure: Error, CustomStringConvertible {
    var description: String
    init(_ description: String) { self.description = description }
}

// MARK: - Fixtures and the standard run

enum W07 {
    /// `Tests/Fixtures/W07`, located from this file.
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/W07")
        .standardizedFileURL

    static func fixtureURL(_ relative: String) -> URL {
        fixturesDirectory.appending(path: relative)
    }

    /// The text of a fixture file, decoded as strict UTF-8 without any other processing.
    static func text(_ relative: String) throws -> String {
        let data = try Data(contentsOf: fixtureURL(relative))
        guard let text = String(data: data, encoding: .utf8) else {
            throw W07Failure("\(relative) is not valid UTF-8")
        }
        return text
    }

    /// Relative paths (and labels) of the generated files (plan section 0.3).
    static let wrapperPath = "\u{05F4}קיט/\u{05F4}קיט.swift"
    static let umbrellaPath = "ביבליאטעק/ביבליאטעק.swift"

    static func expectedWrapper() throws -> String { try text("expected/" + wrapperPath) }
    static func expectedUmbrella() throws -> String { try text("expected/" + umbrellaPath) }
    static func expectedManifestText() throws -> String { try text("expected/manifest.yaml") }

    // MARK: Lexicon (plan section 0.4)

    static func lexiconText(_ name: String) throws -> String { try text("lexicon/\(name)") }

    /// The fixture lexicon; any of the three texts may be replaced.
    static func lexicon(
        canonical: String? = nil, suggested: String? = nil, candidates: String? = nil
    ) throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: try canonical ?? lexiconText("canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try suggested ?? lexiconText("suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try candidates ?? lexiconText("candidates.yaml"), file: "candidates.yaml"))
    }

    // MARK: Inputs (plan section 0.5)

    static func configText() throws -> String { try text("config.yaml") }
    static func selectionText() throws -> String { try text("selection.yaml") }

    static func config(_ text: String? = nil) throws -> BibliotekConfig {
        try BibliotekConfig.load(SourceText(text: try text ?? configText(), file: "config.yaml"))
    }

    static func selection(_ text: String? = nil) throws -> [SelectedSymbol] {
        try BibliotekSelection.load(SourceText(text: try text ?? selectionText(), file: "selection.yaml"))
    }

    static func kit() throws -> InterfaceText {
        InterfaceText(
            module: "Kit", source: SourceText(text: try text("Kit.swiftinterface"), file: "Kit.swiftinterface"))
    }

    static func kitV2() throws -> InterfaceText {
        InterfaceText(
            module: "Kit",
            source: SourceText(text: try text("Kit-v2.swiftinterface"), file: "Kit-v2.swiftinterface"))
    }

    /// The standard run of plan section 0.5; any input may be replaced.
    static func generate(
        interfaces: [InterfaceText]? = nil, config: BibliotekConfig? = nil, selection: [SelectedSymbol]? = nil,
        lexicon: Lexicon? = nil
    ) throws -> BibliotekGeneration {
        try BibliotekGenerator.generate(
            interfaces: try interfaces ?? [kit()], config: try config ?? W07.config(),
            selection: try selection ?? W07.selection(), lexicon: try lexicon ?? W07.lexicon(),
            sdkVersion: "fixture")
    }

    /// The expected manifest, loaded with the label `manifest.yaml`.
    static func expectedManifest() throws -> BibliotekManifest {
        try BibliotekManifest.load(SourceText(text: try expectedManifestText(), file: "manifest.yaml"))
    }

    static func macrosAndSelectorsText() throws -> String { try text("macros-and-selectors.yaml") }

    /// Fixture dictionary 5, labelled `macros-and-selectors.yaml`.
    static func dictionary5() throws -> [MacroSelectorDictionary.Entry] {
        try MacroSelectorDictionary.load(
            SourceText(text: try macrosAndSelectorsText(), file: "macros-and-selectors.yaml"))
    }

    // MARK: Editing texts (lines split on U+000A only; comparisons by scalars)

    /// The lines of `text` without their `\n`; a text ending in `\n` has no empty last line.
    static func lines(_ text: String) -> [String] {
        var result = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        if text.hasSuffix("\n") { result.removeLast() }
        return result
    }

    static func joined(_ lines: [String]) -> String { lines.map { $0 + "\n" }.joined() }

    /// `text` with the one line equal (by scalars) to `old` replaced by `new` (any number of
    /// lines, none deletes it). Fails unless `old` occurs exactly once.
    static func replacingLine(_ old: String, with new: [String], in text: String) throws -> String {
        var all = lines(text)
        let hits = all.indices.filter { scalars(all[$0]) == scalars(old) }
        guard hits.count == 1 else {
            throw W07Failure("line \(fp(old)) occurs \(hits.count) times, expected once")
        }
        all.replaceSubrange(hits[0]...hits[0], with: new)
        return joined(all)
    }

    /// `text` with `new` inserted after 1-based line `line`.
    static func insertingLines(_ new: [String], after line: Int, in text: String) throws -> String {
        var all = lines(text)
        guard line >= 0, line <= all.count else { throw W07Failure("no line \(line)") }
        all.insert(contentsOf: new, at: line)
        return joined(all)
    }

    /// `text` without 1-based lines `range`.
    static func deletingLines(_ range: ClosedRange<Int>, from text: String) throws -> String {
        var all = lines(text)
        guard range.lowerBound >= 1, range.upperBound <= all.count else {
            throw W07Failure("no lines \(range)")
        }
        all.removeSubrange((range.lowerBound - 1)...(range.upperBound - 1))
        return joined(all)
    }

    // MARK: Builders

    static func sig(_ text: String) throws -> Signature { try Signature(parsing: text) }

    static func decl(
        _ kind: DeclarationKind, _ namespace: String, _ english: String, _ contexts: [FallbackClass] = [],
        skip: UnwrappedReason? = nil, line: Int, module: String = "Kit"
    ) throws -> InterfaceDeclaration {
        InterfaceDeclaration(
            kind: kind, module: module, namespace: Namespace(namespace), english: try sig(english),
            contexts: contexts, skip: skip, line: line)
    }

    static func symbol(_ namespace: String, _ kind: DeclarationKind, _ english: String) throws -> InterfaceSymbol {
        InterfaceSymbol(namespace: Namespace(namespace), kind: kind, english: try sig(english))
    }

    static func unwrapped(
        _ namespace: String, _ english: String, _ reason: UnwrappedReason, _ fallback: FallbackClass?,
        words: [String] = []
    ) throws -> UnwrappedSymbol {
        UnwrappedSymbol(
            namespace: Namespace(namespace), english: try sig(english), reason: reason, fallback: fallback,
            words: words)
    }

    /// One (namespace, english, yiddish) triple, rendered exactly.
    static func triple(_ namespace: String, _ english: String, _ yiddish: String) throws -> String {
        triple(Namespace(namespace), try sig(english), try sig(yiddish))
    }

    static func triple(_ namespace: Namespace, _ english: Signature, _ yiddish: Signature) -> String {
        "(\(fp(namespace)), \(fp(english)), \(fp(yiddish)))"
    }

    static func triple(_ entry: DictionaryEntry) -> String {
        triple(entry.namespace, entry.english, entry.yiddish)
    }

    /// Dictionary 2 of the expected manifest as triples, in order (plan section 5.1): the module
    /// entry, then the 18 manifest entries.
    static func expectedTriples() throws -> [String] {
        [
            try triple("#module", "Kit", "\u{05F4}קיט"),
            try triple("Kit", "Box", "\u{05F4}קעסטל"),
            try triple("Kit", "Shape", "\u{05F4}פארעם"),
            try triple("Kit", "Side", "\u{05F4}זייט"),
            try triple("Kit", "Store", "\u{05F4}קראם"),
            try triple("Kit", "makeBox(value:)", "מאך\u{05BE}קעסטל(ווערט:)"),
            try triple("Kit.Box", "Label", "\u{05F4}צעטל"),
            try triple("Kit.Box", "count(of:)", "צאל(פון:)"),
            try triple("Kit.Box", "init(value:)", "(ווערט:)"),
            try triple("Kit.Box", "map(_:)", "מאפע(_:)"),
            try triple("Kit.Box", "reset(to:)", "אפשטעל(צו:)"),
            try triple("Kit.Box", "subscript(slot:)", "subscript(שפאלט:)"),
            try triple("Kit.Box", "value", "ווערט"),
            try triple("Kit.Shape", "area", "שטח"),
            try triple("Kit.Shape", "describe()", "באשרייב()"),
            try triple("Kit.Side", "custom(_:)", "אייגן(_:)"),
            try triple("Kit.Side", "leading", "פארנט"),
            try triple("Kit.Side", "trailing", "הינטן"),
            try triple("Kit.Store", "load()", "לאד()"),
        ]
    }

    /// The (namespace, english) pairs of the 22 selected symbols, in `selection.yaml` order.
    static let selectedPairs: [(String, String)] = [
        ("Kit.Store", "load()"), ("Kit.Box", "map(_:)"), ("Kit", "Box"), ("Kit", "frobnicate()"),
        ("Kit.Box", "value"), ("Kit.Side", "leading"), ("Kit", "makeBox(value:)"), ("Kit.Box", "init(value:)"),
        ("Kit.Box", "reset(to:)"), ("Kit.Box", "count(of:)"), ("Kit.Box", "subscript(slot:)"), ("Kit.Box", "old"),
        ("Kit.Box", "Label"), ("Kit", "Side"), ("Kit.Side", "trailing"), ("Kit.Side", "custom(_:)"),
        ("Kit", "Shape"), ("Kit.Shape", "area"), ("Kit.Shape", "describe()"), ("Kit", "Store"),
        ("Kit.Store", "init()"), ("Kit", "log(_:)"),
    ]

    /// The 4 unwrapped symbols of the standard run (plan sections 1.8, 7.1), in manifest order.
    static func expectedUnwrapped() throws -> [UnwrappedSymbol] {
        [
            try unwrapped("Kit", "frobnicate()", .missingWords, .untranslated, words: ["frobnicate"]),
            try unwrapped("Kit", "log(_:)", .variadic, .variadic),
            try unwrapped("Kit.Box", "old", .deprecated, nil),
            try unwrapped("Kit.Store", "init()", .noRenameNeeded, nil),
        ]
    }

    /// The sense choices of each item of `selection.yaml`, in file order (amendment 1): only
    /// item 9 (line 11) chooses one.
    static func selectedSenses(_ index: Int) -> [String: String] { index == 8 ? ["reset": "restore"] : [:] }

    // MARK: The pile/ fixture (plan section 1.12, amendment 1)

    static let pileWrapperPath = "\u{05F4}הויפן/\u{05F4}הויפן.swift"

    static func pileConfig() throws -> BibliotekConfig {
        try BibliotekConfig.load(SourceText(text: try text("pile/config.yaml"), file: "config.yaml"))
    }

    static func pileSelection() throws -> [SelectedSymbol] {
        try BibliotekSelection.load(SourceText(text: try text("pile/selection.yaml"), file: "selection.yaml"))
    }

    static func pile() throws -> InterfaceText {
        InterfaceText(
            module: "Pile",
            source: SourceText(text: try text("pile/Pile.swiftinterface"), file: "Pile.swiftinterface"))
    }

    /// The standard run on the pile/ inputs with the shared fixture lexicon.
    static func generatePile() throws -> BibliotekGeneration {
        try BibliotekGenerator.generate(
            interfaces: [try pile()], config: try pileConfig(), selection: try pileSelection(),
            lexicon: try lexicon(), sdkVersion: "fixture")
    }

    static func pileExpectedWrapper() throws -> String { try text("pile/expected/" + pileWrapperPath) }
    static func pileExpectedUmbrella() throws -> String { try text("pile/expected/" + umbrellaPath) }
    static func pileExpectedManifestText() throws -> String { try text("pile/expected/manifest.yaml") }

    static let expectedFallbackTasks: [FallbackClass: String] = [
        .requirement: "0901", .override: "0902", .enumCasePattern: "0903", .variadic: "0904",
        .untranslated: "0905",
    ]
}

// MARK: - Comparing texts as bytes

/// Exact comparison of two texts by their UTF-8 bytes; on a difference the message names the
/// first differing line and shows both lines' scalars.
func expectW07Bytes(
    _ actual: String, _ expected: String, _ context: String = "",
    sourceLocation: Testing.SourceLocation = #_sourceLocation
) {
    let a = Array(actual.utf8)
    let e = Array(expected.utf8)
    guard a != e else { return }
    let al = W07.lines(actual)
    let el = W07.lines(expected)
    var detail = "\(a.count) bytes, expected \(e.count)"
    if let i = (0..<max(al.count, el.count)).first(where: { i in
        i >= al.count || i >= el.count || Array(al[i].utf8) != Array(el[i].utf8)
    }) {
        let got = i < al.count ? fp(al[i]) : "(none)"
        let want = i < el.count ? fp(el[i]) : "(none)"
        detail += "; first difference at line \(i + 1): got \(got), expected \(want)"
    } else {
        detail += "; the lines agree, the final line ends differ"
    }
    Issue.record("\(context) UTF-8 bytes differ: \(detail)", sourceLocation: sourceLocation)
}

// MARK: - Fingerprints (exact, scalar-based renderings of values)

func fp(_ n: Namespace) -> String { "ns" + fp(n.path) }

func fp(_ c: [FallbackClass]) -> String { "[" + c.map(\.rawValue).joined(separator: ", ") + "]" }

func fp(_ t: [FallbackClass: String]) -> String {
    "{" + FallbackClass.allCases.compactMap { c in t[c].map { "\(c.rawValue): \(fp($0))" } }.joined(separator: ", ")
        + "}"
}

func fp(_ e: BibliotekError) -> String {
    switch e {
    case .yamlSyntax(let file, _, _): return "yamlSyntax(file=\(fp(file)))"
    case .malformed(let l, let key, let expected): return "malformed(\(fp(l)), \(fp(key)), \(fp(expected)))"
    case .unknownKey(let l, let key): return "unknownKey(\(fp(l)), \(fp(key)))"
    case .missingKey(let l, let key): return "missingKey(\(fp(l)), \(fp(key)))"
    case .unsupportedFormat(let file, let found): return "unsupportedFormat(file=\(fp(file)), found=\(fp(found)))"
    case .invalidValue(let l, let key, let problem):
        return "invalidValue(\(fp(l)), \(fp(key)), \(fp(problem)))"
    case .nameMap(let error): return "nameMap(\(fp(error)))"
    case .moduleInTwoGroups(let module, let first, let second):
        return "moduleInTwoGroups(\(fp(module)), \(fp(first)), \(fp(second)))"
    case .unknownReexport(let group, let reexport): return "unknownReexport(\(fp(group)), \(fp(reexport)))"
    case .fallbackClassWithoutTask(let c): return "fallbackClassWithoutTask(\(c.rawValue))"
    case .interfaceOutsideGroups(let module): return "interfaceOutsideGroups(\(fp(module)))"
    case .interfaceDoesNotParse(let file, let line): return "interfaceDoesNotParse(\(fp(file)), \(line))"
    case .selectedSymbolNotFound(let ns, let english, let l):
        return "selectedSymbolNotFound(\(fp(ns)), \(fp(english)), \(fp(l)))"
    case .selectedTwice(let ns, let english, let first, let second):
        return "selectedTwice(\(fp(ns)), \(fp(english)), \(fp(first)), \(fp(second)))"
    case .moduleNameUntranslatable(let group, let words):
        return "moduleNameUntranslatable(\(fp(group)), [\(words.map { fp($0) }.joined(separator: ", "))])"
    case .collision(let ns, let yiddish, let first, let second):
        return "collision(\(fp(ns)), \(fp(yiddish)), \(fp(first)), \(fp(second)))"
    case .notAWrapperForm(let l, let description): return "notAWrapperForm(\(fp(l)), \(fp(description)))"
    case .unknownSense(let l, let word, let sense):
        return "unknownSense(\(fp(l)), \(fp(word)), \(fp(sense)))"
    case .senseForUnusedWord(let l, let word): return "senseForUnusedWord(\(fp(l)), \(fp(word)))"
    case .twoYiddishNames(let ns, let english, let first, let second):
        return "twoYiddishNames(\(fp(ns)), \(fp(english)), \(fp(first)), \(fp(second)))"
    }
}

func fp(_ g: WrapperGroup) -> String {
    "group(\(fp(g.english)) modules=[\(g.modules.map { fp($0) }.joined(separator: ", "))] reexports=[\(g.reexports.map { fp($0) }.joined(separator: ", "))])"
}

func fp(_ s: InterfaceSource) -> String {
    switch s {
    case .sdkSwiftInterface(let path): return "sdk(\(fp(path)))"
    case .clangSynthesized: return "clang"
    case .file(let path): return "file(\(fp(path)))"
    }
}

func fp(_ l: InterfaceLocation) -> String { "interface(\(fp(l.module)), \(fp(l.source)))" }

func fp(_ senses: [String: String]) -> String {
    let keys = senses.keys.sorted { scalars($0).lexicographicallyPrecedes(scalars($1)) }
    return "{" + keys.map { "\(fp($0)): \(fp(senses[$0]!))" }.joined(separator: ", ") + "}"
}

func fp(_ s: SelectedSymbol) -> String {
    "selected(\(fp(s.namespace)), \(fp(s.english)), \(fp(s.location)), senses=\(fp(s.senses)))"
}

func fp(_ d: InterfaceDeclaration) -> String {
    "decl(\(d.kind.rawValue) module=\(fp(d.module)) \(fp(d.namespace)) \(fp(d.english)) contexts=\(fp(d.contexts)) skip=\(d.skip?.rawValue ?? "nil") line=\(d.line))"
}

func fp(_ m: WrapperModule) -> String {
    "module(\(fp(m.english)) yi=\(fp(m.yiddish)) compiled=\(fp(m.compiled)) reexports=[\(m.reexports.map { fp($0) }.joined(separator: ", "))])"
}

func fp(_ e: ManifestEntry) -> String {
    "entry(\(fp(e.namespace)) en=\(fp(e.english)) yi=\(fp(e.yiddish)) \(e.kind.rawValue) generic=\(e.generic.map { "\($0)" } ?? "nil") fallback=\(fp(e.fallback)))"
}

func fp(_ u: UnwrappedSymbol) -> String {
    "unwrapped(\(fp(u.namespace)) en=\(fp(u.english)) \(u.reason.rawValue) fallback=\(u.fallback?.rawValue ?? "nil") words=[\(u.words.map { fp($0) }.joined(separator: ", "))])"
}

func fp(_ f: GeneratedFile) -> String { "file(\(fp(f.path)), \(Array(f.text.utf8).count) bytes)" }

func fp(_ v: FormViolation) -> String { "violation(\(v.kind.rawValue) \(fp(v.location)) \(fp(v.excerpt)))" }

func fp(_ s: InterfaceSymbol) -> String { "symbol(\(fp(s.namespace)) \(s.kind.rawValue) \(fp(s.english)))" }

func fp(_ e: MacroSelectorDictionary.Entry) -> String {
    "d5(\(fp(e.entry)) task=\(fp(e.task)) argumentsInEnglish=\(e.argumentsInEnglish))"
}

func fp(_ w: BibliotekMissingWord) -> String {
    "missingWord(\(fp(w.english)) ambiguous=\(w.ambiguous) usedBy=[\(w.usedBy.map { fp($0) }.joined(separator: ", "))] senses=[\(w.senses.map { fp($0) }.joined(separator: ", "))])"
}

// MARK: - Expecting errors

/// Runs `body`, which must throw exactly `expected` (compared through `fp`).
func expectBibliotekError<T>(
    _ expected: BibliotekError, _ context: String = "",
    sourceLocation: Testing.SourceLocation = #_sourceLocation,
    _ body: () throws -> T
) {
    do {
        _ = try body()
        Issue.record("\(context) expected \(fp(expected)) but nothing was thrown", sourceLocation: sourceLocation)
    } catch let error as BibliotekError {
        #expect(fp(error) == fp(expected), "\(context)", sourceLocation: sourceLocation)
    } catch {
        Issue.record(
            "\(context) expected \(fp(expected)) but got a different kind of error: \(error)",
            sourceLocation: sourceLocation)
    }
}

/// Runs `body` and returns the `BibliotekError` it threw, or nil if it did not throw. Any other
/// kind of error is recorded as a failure.
func thrownBibliotekError<T>(
    sourceLocation: Testing.SourceLocation = #_sourceLocation,
    _ body: () throws -> T
) -> BibliotekError? {
    do {
        _ = try body()
        return nil
    } catch let error as BibliotekError {
        return error
    } catch {
        Issue.record("unexpected error type: \(error)", sourceLocation: sourceLocation)
        return nil
    }
}
