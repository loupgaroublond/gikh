// W02.6: two entries with the same Yiddish form in the same namespace, or the same Yiddish
// signature in the same type, fail loading with an error that names both entries. The same
// Yiddish word in different namespaces loads fine.
// Plan: docs/w02-test-plan.md section 7. Fixtures: Tests/Fixtures/W02/project.

import Testing
import GikhCore

struct ProjectErrorCase: Sendable, CustomTestStringConvertible {
    let note: String
    let text: String
    let expected: GikhError
    var testDescription: String { note }
}

struct SignatureCase: Sendable, CustomTestStringConvertible {
    let text: String
    let baseName: String
    let labels: [String]?
    var testDescription: String { text }
}

private func fpSignature(_ s: Signature?) -> String { s.map { fp($0) } ?? "nil" }

private let t3 = Loc(file: "t.yaml", line: 3)

@Suite struct W02_6_StrictMaps {

    // MARK: 7a. Collisions fail loading and name both entries

    static let collisionFiles: [String] = [
        "same-yiddish-same-namespace.yaml", "same-signature-same-type.yaml", "initializer-collision.yaml",
        "same-english.yaml", "identical-twice.yaml", "shape-mismatch.yaml", "label-count-mismatch.yaml",
    ]

    static func expectedCollision(_ f: String) throws(GikhError) -> GikhError {
        switch f {
        case "same-yiddish-same-namespace.yaml":
            return .duplicateYiddishName(
                namespace: Namespace("App.Store"),
                first: try projectEntry(f, 3, "App.Store", "items", "זאכן"),
                second: try projectEntry(f, 4, "App.Store", "goods", "זאכן"))
        case "same-signature-same-type.yaml":
            return .duplicateYiddishName(
                namespace: Namespace("App.Loader"),
                first: try projectEntry(f, 3, "App.Loader", "data(from:)", "דאטן(פון:)"),
                second: try projectEntry(f, 4, "App.Loader", "data(of:)", "דאטן(פון:)"))
        case "initializer-collision.yaml":
            return .duplicateYiddishName(
                namespace: Namespace("App.Loader"),
                first: try projectEntry(f, 3, "App.Loader", "init(from:)", "(פון:)"),
                second: try projectEntry(f, 4, "App.Loader", "init(of:)", "(פון:)"))
        case "same-english.yaml":
            return .duplicateEnglishName(
                namespace: Namespace("App.Store"),
                first: try projectEntry(f, 3, "App.Store", "items", "זאכן"),
                second: try projectEntry(f, 4, "App.Store", "items", "חפצים"))
        case "identical-twice.yaml":
            return .duplicateYiddishName(
                namespace: Namespace("App.Store"),
                first: try projectEntry(f, 3, "App.Store", "items", "זאכן"),
                second: try projectEntry(f, 4, "App.Store", "items", "זאכן"))
        case "shape-mismatch.yaml":
            return .signatureShapeMismatch(try projectEntry(f, 3, "App.Loader", "data(from:)", "דאטן"))
        case "label-count-mismatch.yaml":
            return .signatureShapeMismatch(
                try projectEntry(f, 3, "App.List", "insert(_:at:)", "אריינלייגן(_:)"))
        default:
            fatalError("no expectation for \(f)")
        }
    }

    @Test("a collision fails loading and names both entries", arguments: collisionFiles)
    func collisionsFailLoading(_ file: String) throws {
        let source = try W02.source("project/\(file)")
        #expect(source.file == file)
        let expected = try Self.expectedCollision(file)
        expectError(expected) { try ProjectDictionary.load(source) }
    }

    // MARK: 7b. The same Yiddish in different namespaces loads

    @Test func sameYiddishInDifferentNamespacesLoads() throws {
        let f = "different-namespaces.yaml"
        let map = try ProjectDictionary.load(try W02.source("project/\(f)"))
        let expected = [
            try projectEntry(f, 3, "App.Store", "items", "זאכן"),
            try projectEntry(f, 4, "App.Cart", "items", "זאכן"),
            try projectEntry(f, 5, "App.Loader", "data(from:)", "דאטן(פון:)"),
            try projectEntry(f, 6, "App.Loader", "init(of:)", "(פון:)"),
            try projectEntry(f, 7, "App.Loader", "data", "דאטן"),
            try projectEntry(f, 8, "App.Cache", "data(from:)", "דאטן(פון:)"),
        ]
        #expect(map.entries.map { fp($0) } == expected.map { fp($0) })
        #expect(map.entries.allSatisfy { $0.dictionary == .project })

        let items = try Signature(parsing: "items")
        let zachn = try Signature(parsing: "זאכן")
        #expect(fpSignature(map.yiddish(for: items, in: Namespace("App.Cart"))) == fp(zachn))
        #expect(fpSignature(map.yiddish(for: items, in: Namespace("App.Store"))) == fp(zachn))
        #expect(fpSignature(map.english(for: zachn, in: Namespace("App.Store"))) == fp(items))
        #expect(fpSignature(map.english(for: zachn, in: Namespace("App.Cart"))) == fp(items))
        #expect(
            fpSignature(map.english(for: try Signature(parsing: "(פון:)"), in: Namespace("App.Loader")))
                == fp(try Signature(parsing: "init(of:)")))
        // A plain name and a method with the same base name coexist in one namespace.
        #expect(
            fpSignature(map.english(for: try Signature(parsing: "דאטן"), in: Namespace("App.Loader")))
                == fp(try Signature(parsing: "data")))
        #expect(
            fpSignature(map.english(for: try Signature(parsing: "דאטן(פון:)"), in: Namespace("App.Loader")))
                == fp(try Signature(parsing: "data(from:)")))
        #expect(
            fpSignature(map.english(for: try Signature(parsing: "דאטן(פון:)"), in: Namespace("App.Cache")))
                == fp(try Signature(parsing: "data(from:)")))
        #expect(
            fpSignature(map.yiddish(for: try Signature(parsing: "data(from:)"), in: Namespace("App.Cache")))
                == fp(try Signature(parsing: "דאטן(פון:)")))
        // Not mapped: wrong namespace, wrong signature.
        #expect(map.english(for: zachn, in: Namespace("App.Other")) == nil)
        #expect(map.yiddish(for: items, in: Namespace("App.Other")) == nil)
        #expect(map.english(for: try Signature(parsing: "(פון:)"), in: Namespace("App.Store")) == nil)
        #expect(map.yiddish(for: try Signature(parsing: "data"), in: Namespace("App.Store")) == nil)
    }

    // MARK: 7c. Merging dictionaries

    @Test func sameYiddishSignatureInOneTypeAcrossDictionariesFails() throws {
        let first = try plainEntry(.bibliotek, "Foundation.URLSession", "data(from:)", "דאטן(פון:)")
        let second = try plainEntry(.macrosAndSelectors, "Foundation.URLSession", "data(of:)", "דאטן(פון:)")
        expectError(.duplicateYiddishName(namespace: Namespace("Foundation.URLSession"), first: first, second: second)) {
            try NameMap(entries: [first, second])
        }
    }

    @Test func theSameEntriesInDifferentNamespacesMergeWithKeywordAndProjectEntries() throws {
        let a = try plainEntry(.bibliotek, "Foundation.URLSession", "data(from:)", "דאטן(פון:)")
        let b = try plainEntry(.macrosAndSelectors, "Foundation.URLRequest", "data(of:)", "דאטן(פון:)")
        let keyword = DictionaryEntry(
            dictionary: .keywords, namespace: .keywords, english: try Signature(parsing: "for"),
            yiddish: try Signature(parsing: "\u{05E4}\u{05BF}\u{05D0}\u{05B7}ר"), location: nil)
        let project = try plainEntry(.project, "App", "for", "\u{05E4}\u{05BF}\u{05D0}\u{05B7}ר")
        let map = try NameMap(entries: [a, b, keyword, project])
        #expect(map.entries.map { fp($0) } == [a, b, keyword, project].map { fp($0) })
        let forWord = try Signature(parsing: "\u{05E4}\u{05BF}\u{05D0}\u{05B7}ר")
        #expect(fpSignature(map.yiddish(for: try Signature(parsing: "for"), in: .keywords)) == fp(forWord))
        #expect(fpSignature(map.yiddish(for: try Signature(parsing: "for"), in: Namespace("App"))) == fp(forWord))
        #expect(fpSignature(map.english(for: forWord, in: .keywords)) == fp(try Signature(parsing: "for")))
        #expect(
            fpSignature(map.english(for: try Signature(parsing: "דאטן(פון:)"), in: Namespace("Foundation.URLSession")))
                == fp(try Signature(parsing: "data(from:)")))
        #expect(
            fpSignature(map.english(for: try Signature(parsing: "דאטן(פון:)"), in: Namespace("Foundation.URLRequest")))
                == fp(try Signature(parsing: "data(of:)")))
    }

    @Test func sameEnglishInOneTypeAcrossDictionariesFails() throws {
        let first = try plainEntry(.bibliotek, "Foundation.URLSession", "data(from:)", "דאטן(פון:)")
        let second = try plainEntry(.project, "Foundation.URLSession", "data(from:)", "דאטן(פון:)")
        // Both signatures equal: the Yiddish rule is reported first.
        expectError(.duplicateYiddishName(namespace: Namespace("Foundation.URLSession"), first: first, second: second)) {
            try NameMap(entries: [first, second])
        }
        let other = try plainEntry(.project, "Foundation.URLSession", "data(from:)", "זאכן(פון:)")
        expectError(.duplicateEnglishName(namespace: Namespace("Foundation.URLSession"), first: first, second: other)) {
            try NameMap(entries: [first, other])
        }
    }

    @Test func rulesAreCheckedInTheDocumentedOrder() throws {
        let ns = "App.Loader"
        let ok = try plainEntry(.project, ns, "load(from:)", "לאדן(פון:)")
        // Shape mismatch beats a Yiddish duplicate.
        let sameShapeDuplicate = DictionaryEntry(
            dictionary: .project, namespace: Namespace(ns), english: try Signature(parsing: "other(x:)"),
            yiddish: try Signature(parsing: "לאדן(פון:)"), location: nil)
        let wrongShape = DictionaryEntry(
            dictionary: .project, namespace: Namespace(ns), english: try Signature(parsing: "other"),
            yiddish: try Signature(parsing: "לאדן(פון:)"), location: nil)
        expectError(.signatureShapeMismatch(wrongShape)) { try NameMap(entries: [ok, wrongShape]) }
        // (Same shape, same Yiddish signature: duplicate Yiddish.)
        expectError(.duplicateYiddishName(namespace: Namespace(ns), first: ok, second: sameShapeDuplicate)) {
            try NameMap(entries: [ok, sameShapeDuplicate])
        }
        // Entries are checked in the order given: the first failing entry is the one reported.
        let duplicate = try plainEntry(.project, ns, "other(from:)", "לאדן(פון:)")
        expectError(.duplicateYiddishName(namespace: Namespace(ns), first: ok, second: duplicate)) {
            try NameMap(entries: [ok, duplicate, wrongShape])
        }
        // Mismatching label counts.
        let countMismatch = DictionaryEntry(
            dictionary: .project, namespace: Namespace(ns), english: try Signature(parsing: "a(x:y:)"),
            yiddish: try Signature(parsing: "ב(י:)"), location: nil)
        expectError(.signatureShapeMismatch(countMismatch)) { try NameMap(entries: [countMismatch]) }
        // A no-argument call is not a plain name.
        let callVersusPlain = DictionaryEntry(
            dictionary: .project, namespace: Namespace(ns), english: try Signature(parsing: "reload()"),
            yiddish: try Signature(parsing: "לאדן"), location: nil)
        expectError(.signatureShapeMismatch(callVersusPlain)) { try NameMap(entries: [callVersusPlain]) }
    }

    @Test func anEmptyListBuildsAnEmptyMap() throws {
        let map = try NameMap(entries: [])
        #expect(map.entries.isEmpty)
    }

    @Test func identicalEntriesAreNotDeduplicated() throws {
        let e = try plainEntry(.keywords, "#keyword", "for", "\u{05E4}\u{05BF}\u{05D0}\u{05B7}ר")
        expectError(.duplicateYiddishName(namespace: Namespace("#keyword"), first: e, second: e)) {
            try NameMap(entries: [e, e])
        }
    }

    // MARK: 7d. Signature(parsing:)

    static let validSignatures: [SignatureCase] = [
        SignatureCase(text: "data", baseName: "data", labels: nil),
        SignatureCase(text: "reload()", baseName: "reload", labels: []),
        SignatureCase(text: "data(from:)", baseName: "data", labels: ["from"]),
        SignatureCase(text: "insert(_:at:)", baseName: "insert", labels: ["_", "at"]),
        SignatureCase(text: "init(of:)", baseName: "init", labels: ["of"]),
        SignatureCase(text: "(פון:)", baseName: "", labels: ["פון"]),
        SignatureCase(text: "דאטן(פון:)", baseName: "דאטן", labels: ["פון"]),
        SignatureCase(text: "דאטן", baseName: "דאטן", labels: nil),
        SignatureCase(text: "״רייזע־קראם", baseName: "״רייזע־קראם", labels: nil),
        SignatureCase(text: "a(b:c:d:)", baseName: "a", labels: ["b", "c", "d"]),
        SignatureCase(text: "_storage", baseName: "_storage", labels: nil),
        SignatureCase(text: "(_:)", baseName: "", labels: ["_"]),
        SignatureCase(text: "שטעלן(_:פון:)", baseName: "שטעלן", labels: ["_", "פון"]),
    ]

    @Test("a signature parses into base name and labels, and prints back as the same text", arguments: validSignatures)
    func parsesSignature(_ c: SignatureCase) throws {
        let parsed = try Signature(parsing: c.text)
        expectScalars(parsed.baseName, c.baseName, "baseName of \(c.text)")
        #expect(fp(parsed) == fp(Signature(baseName: c.baseName, argumentLabels: c.labels)))
        expectScalars(parsed.text, c.text, "text of \(c.text)")
    }

    static let invalidSignatures: [String] = [
        "", "data(from)", "data(from:", "data from", "data(from:)x", "a.b", "(", "data(:)", "data(from: )",
        "data(from::)", "data(a,b:)", "data (from:)", "data)", ")", "data(from:)(of:)", "data()x", "data(\tfrom:)",
        "data(from:\n)", "da.ta(from:)", "data(fro:m:)x", " data", "data ",
    ]

    @Test("a malformed signature throws invalidSignature without a location", arguments: invalidSignatures)
    func rejectsSignature(_ text: String) {
        expectError(.invalidSignature(text: text, location: nil)) { try Signature(parsing: text) }
    }

    // MARK: 7e. Project-file validation

    private static func entry(_ body: String) -> String { W02.projectText(["{\(body)}"]) }

    static let projectErrors: [ProjectErrorCase] = [
        ProjectErrorCase(
            note: "namespace is #keyword", text: entry(##"namespace: "#keyword", english: items, yiddish: זאכן"##),
            expected: .invalidNamespace(text: "#keyword", location: t3)),
        ProjectErrorCase(
            note: "namespace with an empty component", text: entry("namespace: App..Store, english: items, yiddish: זאכן"),
            expected: .invalidNamespace(text: "App..Store", location: t3)),
        ProjectErrorCase(
            note: "namespace component starts with a digit", text: entry("namespace: 2App, english: items, yiddish: זאכן"),
            expected: .invalidNamespace(text: "2App", location: t3)),
        ProjectErrorCase(
            note: "namespace with a hyphen", text: entry("namespace: App-Store, english: items, yiddish: זאכן"),
            expected: .invalidNamespace(text: "App-Store", location: t3)),
        ProjectErrorCase(
            note: "english signature is unterminated",
            text: entry(#"namespace: App.Store, english: "data(from", yiddish: זאכן"#),
            expected: .invalidSignature(text: "data(from", location: t3)),
        ProjectErrorCase(
            note: "english is not ASCII", text: entry("namespace: App.Store, english: דאטן, yiddish: זאכן"),
            expected: .invalidSignature(text: "דאטן", location: t3)),
        ProjectErrorCase(
            note: "english label is not ASCII",
            text: entry(#"namespace: App.Store, english: "data(פון:)", yiddish: "דאטן(פון:)""#),
            expected: .invalidSignature(text: "data(פון:)", location: t3)),
        ProjectErrorCase(
            note: "english base starts with a digit",
            text: entry("namespace: App.Store, english: 2data, yiddish: זאכן"),
            expected: .invalidSignature(text: "2data", location: t3)),
        ProjectErrorCase(
            note: "yiddish contains a zero-width space",
            text: entry(#"namespace: App.Store, english: items, yiddish: "דא\u200Bטן""#),
            expected: .invalidValue(t3, key: "yiddish", problem: .disallowedCharacter(scalarOffset: 2, scalar: "\u{200B}"))),
        ProjectErrorCase(
            note: "yiddish contains a bidi isolate inside a label",
            text: entry(#"namespace: App.Store, english: "data(from:)", yiddish: "דאטן(פון\u2066:)""#),
            expected: .invalidValue(t3, key: "yiddish", problem: .disallowedCharacter(scalarOffset: 8, scalar: "\u{2066}"))),
        ProjectErrorCase(
            note: "yiddish in presentation form",
            text: entry(#"namespace: App.Store, english: items, yiddish: "\uFB2Eב""#),
            expected: .invalidValue(t3, key: "yiddish", problem: .notStoredForm(storedForm: "\u{05D0}\u{05B7}ב"))),
        ProjectErrorCase(
            note: "yiddish with marks out of order",
            text: entry(#"namespace: App.Store, english: items, yiddish: "ש\u05C2\u05BC""#),
            expected: .invalidValue(t3, key: "yiddish", problem: .notStoredForm(storedForm: "\u{05E9}\u{05BC}\u{05C2}"))),
        ProjectErrorCase(
            note: "yiddish signature is unterminated",
            text: entry(#"namespace: App.Store, english: "data(from:)", yiddish: "דאטן(פון""#),
            expected: .invalidSignature(text: "דאטן(פון", location: t3)),
        ProjectErrorCase(
            note: "missing yiddish", text: entry("namespace: App.Store, english: items"),
            expected: .missingKey(t3, key: "yiddish")),
        ProjectErrorCase(
            note: "missing english", text: entry("namespace: App.Store, yiddish: זאכן"),
            expected: .missingKey(t3, key: "english")),
        ProjectErrorCase(
            note: "missing namespace", text: entry("english: items, yiddish: זאכן"),
            expected: .missingKey(t3, key: "namespace")),
        ProjectErrorCase(
            note: "missing namespace and yiddish: namespace is reported first",
            text: entry("english: items"), expected: .missingKey(t3, key: "namespace")),
        ProjectErrorCase(
            note: "sense is not a project key", text: entry("namespace: App.Store, english: items, yiddish: זאכן, sense: x"),
            expected: .unknownKey(t3, key: "sense")),
        ProjectErrorCase(
            note: "unknown key is reported before a missing key",
            text: entry("namespace: App.Store, english: items, sense: x"), expected: .unknownKey(t3, key: "sense")),
        ProjectErrorCase(
            note: "empty note", text: entry(#"namespace: App.Store, english: items, yiddish: זאכן, note: """#),
            expected: .invalidValue(t3, key: "note", problem: .empty)),
        ProjectErrorCase(
            note: "invalid namespace is reported before an invalid english signature",
            text: entry(##"namespace: "#keyword", english: "data(from", yiddish: זאכן"##),
            expected: .invalidNamespace(text: "#keyword", location: t3)),
        ProjectErrorCase(
            note: "invalid english is reported before an invalid yiddish",
            text: entry(#"namespace: App.Store, english: "data(from", yiddish: "דא\u200Bטן""#),
            expected: .invalidSignature(text: "data(from", location: t3)),
        ProjectErrorCase(
            note: "tier is not a project key", text: "format: 1\ntier: canonical\nnames: []\n",
            expected: .unknownKey(Loc(file: "t.yaml", line: 2), key: "tier")),
        ProjectErrorCase(
            note: "format 2", text: "format: 2\nnames: []\n",
            expected: .unsupportedFormat(file: "t.yaml", found: "2")),
        ProjectErrorCase(
            note: "no format", text: "names: []\n",
            expected: .unsupportedFormat(file: "t.yaml", found: nil)),
        ProjectErrorCase(
            note: "no names", text: "format: 1\n",
            expected: .missingKey(Loc(file: "t.yaml", line: 1), key: "names")),
        ProjectErrorCase(
            note: "names is not a list", text: "format: 1\nnames: x\n",
            expected: .wrongType(Loc(file: "t.yaml", line: 2), key: "names", expected: .list)),
        ProjectErrorCase(
            note: "an item is not a mapping", text: "format: 1\nnames:\n  - x\n",
            expected: .notAMapping(t3)),
        ProjectErrorCase(
            note: "empty document", text: "", expected: .notAMapping(Loc(file: "t.yaml", line: 1))),
        ProjectErrorCase(
            note: "the first invalid entry wins over later duplicates",
            text: W02.projectText([
                "{namespace: 2App, english: items, yiddish: זאכן}",
                "{namespace: App.Store, english: items, yiddish: זאכן}",
                "{namespace: App.Store, english: goods, yiddish: זאכן}",
            ]),
            expected: .invalidNamespace(text: "2App", location: t3)),
        ProjectErrorCase(
            note: "strict-map errors carry the location of each entry's dash",
            text: W02.projectText([
                "{namespace: App.Store, english: items, yiddish: זאכן}",
                "{namespace: App.Store, english: goods, yiddish: זאכן, note: second}",
            ]),
            expected: .duplicateYiddishName(
                namespace: Namespace("App.Store"),
                first: DictionaryEntry(
                    dictionary: .project, namespace: Namespace("App.Store"),
                    english: Signature(baseName: "items", argumentLabels: nil),
                    yiddish: Signature(baseName: "זאכן", argumentLabels: nil), location: t3),
                second: DictionaryEntry(
                    dictionary: .project, namespace: Namespace("App.Store"),
                    english: Signature(baseName: "goods", argumentLabels: nil),
                    yiddish: Signature(baseName: "זאכן", argumentLabels: nil),
                    location: Loc(file: "t.yaml", line: 4)))),
    ]

    @Test("project-dictionary validation", arguments: projectErrors)
    func projectValidation(_ c: ProjectErrorCase) {
        expectError(c.expected) { try ProjectDictionary.load(SourceText(text: c.text, file: "t.yaml")) }
    }

    @Test func yamlSyntaxErrorIsReported() {
        let error = thrownError { try ProjectDictionary.load(SourceText(text: "format: 1\nnames: [\n", file: "t.yaml")) }
        guard case .yamlSyntax(let file, _, _)? = error else {
            Issue.record("expected yamlSyntax, got \(String(describing: error))")
            return
        }
        #expect(file == "t.yaml")
    }

    @Test func aValidProjectFileLoadsWithNotesAndNamespaces() throws {
        let text = W02.projectText([
            "{namespace: Foundation.URLSession, english: \"init(_:)\", yiddish: \"(_:)\", note: a note}",
            "{namespace: App_1.Sub2, english: _private, yiddish: _פריוואט}",
            #"{namespace: App, english: "add(trip:)", yiddish: "צולייגן(רייזע:)"}"#,
        ])
        let map = try ProjectDictionary.load(SourceText(text: text, file: "t.yaml"))
        let expected = [
            try projectEntry("t.yaml", 3, "Foundation.URLSession", "init(_:)", "(_:)"),
            try projectEntry("t.yaml", 4, "App_1.Sub2", "_private", "_פריוואט"),
            try projectEntry("t.yaml", 5, "App", "add(trip:)", "צולייגן(רייזע:)"),
        ]
        #expect(map.entries.map { fp($0) } == expected.map { fp($0) })
    }

    @Test func theProjectDictionaryFileNameIsExact() {
        expectScalars(
            ProjectDictionary.fileName,
            [0x05DC, 0x05E2, 0x05E7, 0x05E1, 0x05D9, 0x05E7, 0x05D0, 0x05DF, 0x2E, 0x79, 0x61, 0x6D, 0x6C])
    }
}
