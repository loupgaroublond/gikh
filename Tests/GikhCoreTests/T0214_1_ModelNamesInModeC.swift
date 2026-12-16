// Task 0214 (tests first; report: evidence/W09/0214-tests-report.md): B→C gives a SwiftData `@״מאָדעל` class and each
// of its persisted stored properties an ASCII name in Mode C, at the declaration and at every use, with a
// `typealias <Yiddish> = <ASCII>` beside the class; C→B gives the Yiddish back (D-0179, the default of question L1;
// diagnosis: evidence/W09/0178/diagnosis.md). Mode B is unchanged.
//
// How the tests call B→C: through the `gikh` executable of this build, `gikh to-hybrid <files> -o <dir> [--project <dir>
// --module Library] --fallback-report <tsv>`, because the project's names table (`לעקסיקאן.yaml`, the dictionary the
// English names come from) reaches B→C only that way; the in-process `ModeCDictionaries` has no slot for it, and the
// slot is the implementer's to choose. C→B is in process (`CToB.transpile` with the `.gikhmap` the command wrote).
//
// What the tests pin, and what they leave to the implementer:
//  * With an entry in the names table (Tests/Fixtures/T0214/proj, namespace `Library`): the English name, exactly.
//  * Without: an ASCII name that is a valid, non-keyword Swift identifier, the same at every use, different for
//    different Yiddish names, the same on every run, and that C→B turns back into the Yiddish. Which spelling: not pinned.
//  * Where the `typealias` stands: not pinned (only that it is there once and spells `typealias <Yiddish> = <ASCII>`).
//    Fragments are asserted with `contains`, never as whole files, so a line the alias adds does not matter.
//  * The class label of the report rows B→C writes for the renames: not pinned (see the two report tests).
//  * Init parameters and argument labels, local variables, computed properties, methods, `@״דורכגײענדיק`
//    (`@Transient`) properties, types without the macro and the same-named property of a non-model type are not renamed.
//    The receiver of a member access is taken to be known where the program says its type in the same line or the
//    signature (`ס: ״בוך`), as the fixtures do; a receiver whose type must be inferred is not tested.
//
// RED at the base (B→C writes every Yiddish model and property name as it is). GREEN controls (pass at the base and
// must keep passing): the non-model class, the computed property, the method, the transient property, local variables
// and strings, the type without the macro, the report's ordinary rows, the Mode B formatter and `gikh verify`.
// Fixtures: Tests/Fixtures/T0214/ (proj = the names table, example = a copy of Examples/swiftdata/Sources). The
// end-to-end proof, which runs the program, is scripts/w09/t0214-store.sh (needs no screen).

import Foundation
import Testing
import GikhCore

@Suite struct T0214_1_ModelNamesInModeC {

    // MARK: Support

    static let fixtures: URL = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../Fixtures/T0214")
        .standardizedFileURL

    /// The classes of the fallback report that exist at the head (docs/b-to-c.md §4.11).
    static let ordinaryClasses: Set<String> = [
        "requirement", "override", "enum-case-pattern", "variadic", "macro", "macro-argument", "selector", "attribute",
        "builtin-label", "tuple-label", "key-path", "untranslated",
    ]

    static let keywords: Set<String> = [
        "class", "struct", "enum", "protocol", "extension", "func", "var", "let", "init", "deinit", "subscript", "import",
        "if", "else", "for", "while", "repeat", "switch", "case", "default", "break", "continue", "return", "throw", "throws",
        "try", "catch", "do", "in", "is", "as", "self", "Self", "super", "nil", "true", "false", "static", "public", "private",
        "internal", "open", "final", "where", "guard", "defer", "any", "some", "operator", "typealias", "associatedtype",
        "inout", "fileprivate", "rethrows", "Any", "Type", "Protocol",
    ]

    /// The common part of the test programs: two models, a to-many relationship and its inverse. `זײַט־צאָל` has no entry
    /// in the names table; every other name has one.
    static let prelude = """
        אימפּאָרט ״גיך־דאַטן

        @״מאָדעל
        ענדגילטיק קלאַס ״מחבר {
            באַשטימען נאָמען: ״שטריקל
            @״באַציִונג(אױסמעקן־כּלל: .קאַסקאַד, אומגעקערט: /״בוך.מחבר) באַשטימען ביכער: [״בוך] = []
        }

        @״מאָדעל
        ענדגילטיק קלאַס ״בוך {
            באַשטימען טיטל: ״שטריקל
            באַשטימען זײַט־צאָל: ״גאַנץ
            באַשטימען מחבר: ״מחבר?
        }

        """

    /// A non-model class with the property name `טיטל`, for the negative cases.
    static let plan = """
        ענדגילטיק קלאַס ״פּלאַן {
            באַשטימען טיטל: ״שטריקל = ⁨""⁩
        }

        """

    struct Converted {
        var code: String
        var map: String
        var modeB: String
        var path: URL
    }

    struct Run {
        var status: Int32
        var stderr: String
        var files: [Converted]
        var report: String
        var directory: URL
        func remove() { try? FileManager.default.removeItem(at: directory) }
        /// The fallback report rows: `[file, line, column, class, task, english, yiddish]`.
        var rows: [[String]] {
            report.split(separator: "\n").map { $0.split(separator: "\t", omittingEmptySubsequences: false).map(String.init) }
        }
        var code: String { files[0].code }
    }

    static func formatted(_ modeB: String) throws -> String {
        try ModeBFormatter.format(modeB, spellings: .none).text
    }

    /// Writes each Mode B text (formatted first) as `f<n>.gikh` and runs `gikh to-hybrid` on all of them as one target.
    /// `names`: the project's names table (module `Library`) is given. The caller removes the directory (`defer { run.remove() }`).
    static func convert(_ sources: [String], names: Bool = true) throws -> Run {
        let root = try W08R.temporaryDirectory("t0214")
        let input = root.appending(path: "in")
        try FileManager.default.createDirectory(at: input, withIntermediateDirectories: true)
        var formattedTexts: [String] = []
        var paths: [URL] = []
        for (index, source) in sources.enumerated() {
            let text = try formatted(source)
            let url = input.appending(path: "f\(index).gikh")
            try Data(text.utf8).write(to: url)
            formattedTexts.append(text)
            paths.append(url)
        }
        var arguments = ["to-hybrid"] + paths.map(\.path) + ["-o", root.appending(path: "out").path]
        arguments += ["--fallback-report", root.appending(path: "report.tsv").path]
        if names {
            let project = root.appending(path: "proj")
            try FileManager.default.copyItem(at: fixtures.appending(path: "proj"), to: project)
            arguments += ["--project", project.path, "--module", "Library"]
        }
        let result = try W08R.run(try W08R.gikhExecutable(), arguments, in: root)
        var files: [Converted] = []
        for (index, url) in paths.enumerated() {
            let swift = root.appending(path: "out/f\(index).swift")
            let map = root.appending(path: "out/f\(index).gikhmap")
            files.append(
                Converted(
                    code: (try? String(contentsOf: swift, encoding: .utf8)) ?? "",
                    map: (try? String(contentsOf: map, encoding: .utf8)) ?? "", modeB: formattedTexts[index], path: url))
        }
        let report = (try? String(contentsOf: root.appending(path: "report.tsv"), encoding: .utf8)) ?? ""
        return Run(status: result.status, stderr: result.standardError, files: files, report: report, directory: root)
    }

    /// `convert` of the prelude followed by `snippet`, in one file.
    static func program(_ snippet: String, names: Bool = true) throws -> Run {
        try convert([prelude + "\n" + snippet], names: names)
    }

    static func contains(_ haystack: String, _ needle: String) -> Bool { occurrences(haystack, needle) > 0 }

    /// The number of (non-overlapping) occurrences, compared as UTF-8 bytes.
    static func occurrences(_ haystack: String, _ needle: String) -> Int {
        let h = Array(haystack.utf8)
        let n = Array(needle.utf8)
        guard !n.isEmpty, h.count >= n.count else { return 0 }
        var count = 0
        var i = 0
        while i <= h.count - n.count {
            if h[i..<(i + n.count)].elementsEqual(n) {
                count += 1
                i += n.count
            } else {
                i += 1
            }
        }
        return count
    }

    /// Expects every fragment in `code`, one expectation each so that a failure names the fragment.
    static func expectContains(
        _ code: String, _ fragments: [String], sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        for fragment in fragments {
            #expect(contains(code, fragment), "Mode C lacks: \(fragment)\n--- Mode C\n\(code)", sourceLocation: sourceLocation)
        }
    }

    static func expectAbsent(
        _ code: String, _ fragments: [String], sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        for fragment in fragments {
            #expect(!contains(code, fragment), "Mode C still has: \(fragment)\n--- Mode C\n\(code)", sourceLocation: sourceLocation)
        }
    }

    static func expectSucceeded(_ run: Run, sourceLocation: Testing.SourceLocation = #_sourceLocation) {
        #expect(run.status == 0, "gikh to-hybrid: exit \(run.status)\n\(run.stderr)", sourceLocation: sourceLocation)
    }

    static func isIdentifier(_ name: String) -> Bool {
        guard let first = name.unicodeScalars.first, first.isASCII, first == "_" || first.properties.isAlphabetic else { return false }
        return name.unicodeScalars.allSatisfy { $0.isASCII && ($0 == "_" || $0.properties.isAlphabetic || ("0"..."9").contains($0)) }
            && !keywords.contains(name)
    }

    /// `X` of `typealias <yiddish> = X` (the first), or nil.
    static func aliasTarget(_ code: String, _ yiddish: String) -> String? {
        let marker = "typealias \(yiddish) = "
        guard let range = code.range(of: marker) else { return nil }
        let rest = code[range.upperBound...]
        return String(rest.prefix { !$0.isWhitespace })
    }

    /// The names of the `var <name>: <type>` declarations of that type, in order.
    static func propertyNames(_ code: String, ofType type: String) -> [String] {
        var result: [String] = []
        for line in code.split(separator: "\n") {
            let trimmed = line.drop { $0 == " " }
            guard let varRange = trimmed.range(of: "var ") else { continue }
            let rest = trimmed[varRange.upperBound...]
            guard let colon = rest.firstIndex(of: ":") else { continue }
            let name = String(rest[..<colon])
            let after = rest[rest.index(after: colon)...].drop { $0 == " " }
            if String(after.prefix { !$0.isWhitespace && $0 != "=" }) == type { result.append(name) }
        }
        return result
    }

    static func roundTrip(_ file: Converted) throws -> String {
        let map = try SourceMap.parse(file.map)
        return try CToB.transpile(file.code, sourceMap: map, keywords: KeywordTable.compiled)
    }

    // MARK: 1. Declarations (with an entry in the names table)

    /// The macro keeps its Yiddish name (T0227); the class under it is written with the English name of the table.
    @Test func theModelClassesAreDeclaredWithTheirEnglishNames() throws {
        let run = try Self.program("")
        defer { run.remove() }
        Self.expectSucceeded(run)
        Self.expectContains(run.code, ["@״מאָדעל\nfinal class Author {", "@״מאָדעל\nfinal class Book {"])
    }

    @Test func aTypealiasOfTheYiddishNameStandsForEachModel() throws {
        let run = try Self.program("")
        defer { run.remove() }
        #expect(Self.occurrences(run.code, "typealias ״מחבר = Author") == 1, "\(run.code)")
        #expect(Self.occurrences(run.code, "typealias ״בוך = Book") == 1, "\(run.code)")
    }

    @Test func storedPropertiesAreDeclaredWithTheirEnglishNames() throws {
        let run = try Self.program("")
        defer { run.remove() }
        Self.expectContains(run.code, ["    var name: ״שטריקל\n", "    var title: ״שטריקל\n", "    var author: Author?\n"])
        Self.expectAbsent(run.code, ["var נאָמען", "var טיטל", "var מחבר"])
    }

    @Test func aStoredPropertyUnderAnAttributeKeepsTheAttributeAndTakesTheEnglishName() throws {
        let run = try Self.convert([
            "אימפּאָרט ״גיך־דאַטן\n@״מאָדעל\nענדגילטיק קלאַס ״מחבר {\n    @״אַטריבוט(.אײנציקאַרטיק) באַשטימען נאָמען: ״שטריקל\n}\n"
        ])
        defer { run.remove() }
        Self.expectContains(run.code, ["@Attribute(.unique) var name: ״שטריקל"])
        Self.expectAbsent(run.code, ["נאָמען"])
    }

    @Test func aRelationshipPropertyAndItsInverseKeyPathAreEnglish() throws {
        let run = try Self.program("")
        defer { run.remove() }
        Self.expectContains(run.code, ["@Relationship(deleteRule: .cascade, inverse: \\Book.author) var books: [Book] = []"])
        Self.expectAbsent(run.code, ["ביכער"])
    }

    @Test func theInverseKeyPathInTheOtherClassIsEnglishToo() throws {
        let modeB = """
            אימפּאָרט ״גיך־דאַטן
            @״מאָדעל
            ענדגילטיק קלאַס ״מחבר {
                באַשטימען ביכער: [״בוך] = []
            }
            @״מאָדעל
            ענדגילטיק קלאַס ״בוך {
                @״באַציִונג(אױסמעקן־כּלל: .אַנולירן, אומגעקערט: /״מחבר.ביכער) באַשטימען מחבר: ״מחבר?
            }

            """
        let run = try Self.convert([modeB])
        defer { run.remove() }
        Self.expectContains(run.code, ["@Relationship(deleteRule: .nullify, inverse: \\Author.books) var author: Author?"])
    }

    // MARK: 2. Uses: member access

    @Test func aMemberAccessOnATypedParameterIsEnglish() throws {
        let run = try Self.program("פֿונקציע א(ס: ״בוך) -> ״שטריקל {\n    צוריק ס.טיטל\n}\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["func א(ס: Book) -> ״שטריקל {\n    return ס.title\n}"])
    }

    @Test func aChainedMemberAccessIsEnglishAtEveryStep() throws {
        let run = try Self.program("פֿונקציע א(ס: ״בוך) -> ״שטריקל? {\n    צוריק ס.מחבר?.נאָמען\n}\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["return ס.author?.name"])
    }

    @Test func anAssignmentToAStoredPropertyIsEnglish() throws {
        let run = try Self.program("פֿונקציע א(ס: ״בוך) {\n    ס.טיטל = ⁨\"x\"⁩\n}\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["ס.title = \"x\""])
    }

    @Test func selfDotInAnInitializerIsEnglishAndTheParameterKeepsItsName() throws {
        let modeB = """
            אימפּאָרט ״גיך־דאַטן
            @״מאָדעל
            ענדגילטיק קלאַס ״בוך {
                באַשטימען טיטל: ״שטריקל
                שאַפֿן(טיטל: ״שטריקל) {
                    זיך.טיטל = טיטל
                }
            }

            """
        let run = try Self.convert([modeB])
        defer { run.remove() }
        Self.expectContains(run.code, ["self.title = טיטל"])
    }

    /// A bare name inside the class's own method is the stored property (implicit `self`).
    @Test func aBareUseInsideTheClassItselfIsEnglish() throws {
        let modeB = """
            אימפּאָרט ״גיך־דאַטן
            @״מאָדעל
            ענדגילטיק קלאַס ״בוך {
                באַשטימען טיטל: ״שטריקל
                פֿונקציע קורצער() -> ״שטריקל {
                    צוריק טיטל
                }
            }

            """
        let run = try Self.convert([modeB])
        defer { run.remove() }
        Self.expectContains(run.code, ["func קורצער() -> ״שטריקל {\n        return title\n    }"])
    }

    @Test func aCallOfTheInitializerUsesTheEnglishTypeName() throws {
        let run = try Self.program("פֿונקציע א() -> ״בוך {\n    צוריק ״בוך()\n}\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["func א() -> Book {\n    return Book()\n}"])
    }

    // MARK: 3. Uses: types

    @Test func anArrayAndAnOptionalOfAModelUseTheEnglishName() throws {
        let run = try Self.program("באַשטימען ס: [״בוך] = []\nבאַשטימען ת: ״בוך? = גאָרנישט\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["var ס: [Book] = []", "var ת: Book? = nil"])
    }

    @Test func aGenericArgumentUsesTheEnglishName() throws {
        let run = try Self.program("לאָז ב = ״ברענגען־באַשרײַבער<״בוך>()\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["let ב = ״ברענגען־באַשרײַבער<Book>()"])
    }

    @Test func aMetatypeUsesTheEnglishName() throws {
        let run = try Self.program("לאָז ט = ״בוך.זיך\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["let ט = Book.self"])
    }

    @Test func aDictionaryAndATupleOfAModelUseTheEnglishName() throws {
        let run = try Self.program("באַשטימען ד: [״שטריקל: ״בוך] = [:]\nבאַשטימען ז: (״בוך, ״מחבר)? = גאָרנישט\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["var ד: [״שטריקל: Book] = [:]", "var ז: (Book, Author)? = nil"])
    }

    // MARK: 4. Uses: key paths, predicates, queries, descriptors, schema

    @Test func aKeyPathUsesTheEnglishRootAndComponent() throws {
        let run = try Self.program("לאָז ק = /״בוך.טיטל\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["let ק = \\Book.title"])
    }

    @Test func aKeyPathThroughARelationshipIsEnglishAtEveryComponent() throws {
        let run = try Self.program("לאָז ק = /״בוך.מחבר.נאָמען\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["let ק = \\Book.author.name"])
    }

    @Test func aPredicateBodyUsesTheEnglishMember() throws {
        let run = try Self.program("לאָז פ = #״פּרעדיקאַט<״בוך> { ב אין ב.טיטל == ⁨\"x\"⁩ }\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["let פ = #״פּרעדיקאַט<Book> { ב in ב.title == \"x\" }"])
    }

    @Test func aPredicateBodyFollowsARelationship() throws {
        let run = try Self.program("לאָז פ = #״פּרעדיקאַט<״בוך> { ב אין ב.מחבר?.נאָמען == ⁨\"x\"⁩ }\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["let פ = #״פּרעדיקאַט<Book> { ב in ב.author?.name == \"x\" }"])
    }

    @Test func aQuerySortKeyPathIsEnglish() throws {
        let run = try Self.program("@״אָנפֿרעג(סאָרטירן: /״בוך.טיטל) פּריװאַט באַשטימען ביכער־ליסטע: [״בוך]\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["@״אָנפֿרעג(סאָרטירן: \\Book.title) private var ביכער־ליסטע: [Book]"])
    }

    @Test func aQueryFilterPredicateIsEnglish() throws {
        let modeB = "@״אָנפֿרעג(פֿילטרירן: #״פּרעדיקאַט<״בוך> { ב אין ב.טיטל == ⁨\"x\"⁩ }) פּריװאַט באַשטימען ביכער־ליסטע: [״בוך]\n"
        let run = try Self.program(modeB)
        defer { run.remove() }
        Self.expectContains(run.code, ["#״פּרעדיקאַט<Book> { ב in ב.title == \"x\" }) private var ביכער־ליסטע: [Book]"])
    }

    @Test func aFetchDescriptorWithASortDescriptorIsEnglish() throws {
        let modeB = "לאָז ב = ״ברענגען־באַשרײַבער<״בוך>(סאָרטירן־דורך: [״סאָרטירן־באַשרײַבער(/״בוך.טיטל)])\n"
        let run = try Self.program(modeB)
        defer { run.remove() }
        Self.expectContains(run.code, ["let ב = ״ברענגען־באַשרײַבער<Book>(", "\\Book.title"])
    }

    @Test func theSchemaListUsesTheEnglishNames() throws {
        let run = try Self.program("לאָז ס = ״סכעמע([״מחבר.זיך, ״בוך.זיך])\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["let ס = ״סכעמע([Author.self, Book.self])"])
    }

    @Test func aModelContainerForAModelUsesTheEnglishName() throws {
        let run = try Self.program("לאָז ה = פּרובירן? ״מאָדעל־באַהעלטער(פֿאַר: ״בוך.זיך)\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["for: Book.self"])
    }

    // MARK: 5. Uses: extensions of a model

    @Test func anExtensionOfAModelNamesTheEnglishClassAndUsesEnglishMembersInside() throws {
        let run = try Self.program("פֿאַרלענגערונג ״בוך {\n    באַשטימען קורץ: ״שטריקל {\n        טיטל\n    }\n}\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["extension Book {\n    var קורץ: ״שטריקל {\n        title\n    }\n}"])
    }

    @Test func aConstrainedExtensionNamesTheEnglishClass() throws {
        let run = try Self.program("פֿאַרלענגערונג ״רײע װוּ ״עלעמענט == ״בוך {\n}\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["== Book {"])
        Self.expectAbsent(run.code, ["== ״בוך"])
    }

    // MARK: 6. Not renamed

    /// A computed property is not persisted: its declaration and its uses keep the Yiddish name.
    @Test func aComputedPropertyKeepsItsYiddishNameAtTheDeclarationAndAtTheUse() throws {
        let modeB = "פֿאַרלענגערונג ״בוך {\n    באַשטימען קורץ: ״שטריקל {\n        טיטל\n    }\n}\nפֿונקציע א(ס: ״בוך) -> ״שטריקל {\n    צוריק ס.קורץ\n}\n"
        let run = try Self.program(modeB)
        defer { run.remove() }
        Self.expectContains(run.code, ["var קורץ: ״שטריקל {", "return ס.קורץ"])
    }

    @Test func aMethodKeepsItsYiddishName() throws {
        let modeB = "פֿאַרלענגערונג ״בוך {\n    פֿונקציע מאַכן־קורץ() { }\n}\nפֿונקציע א(ס: ״בוך) {\n    ס.מאַכן־קורץ()\n}\n"
        let run = try Self.program(modeB)
        defer { run.remove() }
        Self.expectContains(run.code, ["func מאַכן־קורץ() { }", "ס.מאַכן־קורץ()"])
    }

    @Test func aTransientPropertyKeepsItsYiddishNameAtTheDeclarationAndAtTheUse() throws {
        let modeB = """
            אימפּאָרט ״גיך־דאַטן
            @״מאָדעל
            ענדגילטיק קלאַס ״בוך {
                באַשטימען טיטל: ״שטריקל
                @״דורכגײענדיק באַשטימען ציטירט: ״בול = פֿאַלש
            }
            פֿונקציע א(ס: ״בוך) -> ״בול {
                צוריק ס.ציטירט
            }

            """
        let run = try Self.convert([modeB])
        defer { run.remove() }
        Self.expectContains(run.code, ["@Transient var ציטירט: ״בול = false", "return ס.ציטירט", "var title: ״שטריקל"])
    }

    /// The local `טיטל` is not the stored property; the model's `title` on the same line of reasoning is.
    @Test func aLocalVariableWithTheNameOfAPropertyKeepsItsName() throws {
        let modeB = "פֿונקציע א(ס: ״בוך) -> ״שטריקל {\n    לאָז טיטל = ⁨\"x\"⁩\n    צוריק טיטל + ס.טיטל\n}\n"
        let run = try Self.program(modeB)
        defer { run.remove() }
        Self.expectContains(run.code, ["let טיטל = \"x\"", "return טיטל + ס.title"])
    }

    /// Inside the class a local variable shadows the stored property.
    @Test func aLocalVariableInAMethodOfTheClassShadowsTheProperty() throws {
        let modeB = """
            אימפּאָרט ״גיך־דאַטן
            @״מאָדעל
            ענדגילטיק קלאַס ״בוך {
                באַשטימען טיטל: ״שטריקל
                פֿונקציע א() -> ״שטריקל {
                    לאָז טיטל = ⁨"x"⁩
                    צוריק טיטל
                }
            }

            """
        let run = try Self.convert([modeB])
        defer { run.remove() }
        Self.expectContains(run.code, ["let טיטל = \"x\"\n        return טיטל\n", "var title: ״שטריקל"])
    }

    /// Controls, no rename on either side: a transient property, a local variable and a string.
    @Test func aTransientPropertyAloneKeepsItsName() throws {
        let modeB = "אימפּאָרט ״גיך־דאַטן\n@״מאָדעל\nענדגילטיק קלאַס ״בוך {\n    @״דורכגײענדיק באַשטימען ציטירט: ״בול = פֿאַלש\n}\nפֿונקציע א(ס: ״בוך) -> ״בול {\n    צוריק ס.ציטירט\n}\n"
        let run = try Self.convert([modeB])
        defer { run.remove() }
        Self.expectContains(run.code, ["@Transient var ציטירט: ״בול = false", "return ס.ציטירט"])
    }

    @Test func aLocalVariableAloneKeepsItsName() throws {
        let run = try Self.program("פֿונקציע א() -> ״שטריקל {\n    לאָז טיטל = ⁨\"x\"⁩\n    צוריק טיטל\n}\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["let טיטל = \"x\"\n    return טיטל\n"])
    }

    @Test func aStringAloneIsNotRewritten() throws {
        let run = try Self.program("// ״בוך טיטל\nלאָז ט = ⁨\"״בוך טיטל\"⁩\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["// ״בוך טיטל\n", "let ט = \"״בוך טיטל\""])
    }

    /// Control: a class without the macro keeps its Yiddish name and properties, and gets no typealias.
    @Test func aClassWithoutTheMacroIsUnchanged() throws {
        let run = try Self.program(Self.plan + "\nפֿונקציע א(פּ: ״פּלאַן) -> ״שטריקל {\n    צוריק פּ.טיטל\n}\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["final class ״פּלאַן {\n    var טיטל: ״שטריקל = \"\"\n}", "return פּ.טיטל"])
        Self.expectAbsent(run.code, ["typealias ״פּלאַן"])
    }

    /// A non-model type's property with the name of a model's property keeps it; the model's is renamed in the same file.
    @Test func aNonModelPropertyWithTheNameOfAModelPropertyIsNotRenamed() throws {
        let modeB = Self.plan + "\nפֿונקציע א(פּ: ״פּלאַן, ס: ״בוך) -> ״שטריקל {\n    צוריק פּ.טיטל + ס.טיטל\n}\n"
        let run = try Self.program(modeB)
        defer { run.remove() }
        Self.expectContains(run.code, ["var טיטל: ״שטריקל = \"\"", "return פּ.טיטל + ס.title"])
    }

    /// Strings and comments are text, not uses.
    @Test func aStringAndACommentAreNotRewritten() throws {
        let modeB = "// ״בוך טיטל\nלאָז ט = ⁨\"״בוך טיטל\"⁩\nלאָז ב = ״בוך()\n"
        let run = try Self.program(modeB)
        defer { run.remove() }
        Self.expectContains(run.code, ["// ״בוך טיטל\n", "let ט = \"״בוך טיטל\"", "let ב = Book()"])
    }

    // MARK: 7. Across files

    static let usageFile = """
        אימפּאָרט ״גיך־דאַטן
        פֿונקציע א(ס: ״בוך) -> ״שטריקל {
            לאָז ק = /״בוך.טיטל
            לאָז פ = #״פּרעדיקאַט<״בוך> { ב אין ב.טיטל == ס.טיטל }
            צוריק ס.מחבר?.נאָמען ?? ⁨""⁩
        }

        """

    @Test func theUsesInAnotherFileOfTheTargetAreEnglish() throws {
        let run = try Self.convert([Self.prelude, Self.usageFile])
        defer { run.remove() }
        Self.expectSucceeded(run)
        Self.expectContains(
            run.files[1].code,
            [
                "func א(ס: Book) -> ״שטריקל {", "let ק = \\Book.title", "#״פּרעדיקאַט<Book> { ב in ב.title == ס.title }",
                "return ס.author?.name ?? \"\"",
            ])
    }

    @Test func aSameNamedPropertyOfANonModelInAnotherFileIsNotRenamed() throws {
        let other = "אימפּאָרט ״גיך־דאַטן\nפֿונקציע א(פּ: ״פּלאַן) -> ״שטריקל {\n    צוריק פּ.טיטל\n}\n"
        let run = try Self.convert([Self.prelude + "\n" + Self.plan, other])
        defer { run.remove() }
        Self.expectContains(run.files[1].code, ["return פּ.טיטל"])
        Self.expectContains(run.files[0].code, ["var title: ״שטריקל\n"])
    }

    // MARK: 8. Names without an entry in the names table

    static let noEntry = """
        אימפּאָרט ״גיך־דאַטן
        @״מאָדעל
        ענדגילטיק קלאַס ״זאַך {
            באַשטימען פּרײַז: ״גאַנץ
            באַשטימען שם־אַרטיקל: ״שטריקל
        }
        פֿונקציע א(ז: ״זאַך) -> ״גאַנץ {
            צוריק ז.פּרײַז
        }

        """

    @Test func aModelWithoutAnEntryGetsAnAsciiNameAndAnAlias() throws {
        let run = try Self.convert([Self.noEntry])
        defer { run.remove() }
        let target = try #require(Self.aliasTarget(run.code, "״זאַך"), "no typealias for ״זאַך\n\(run.code)")
        #expect(Self.isIdentifier(target), "\(target)")
        Self.expectContains(run.code, ["@״מאָדעל\nfinal class \(target) {", "func א(ז: \(target)) -> ״גאַנץ {"])
        #expect(Self.occurrences(run.code, "״זאַך") == 1, "the Yiddish name stands in the alias only\n\(run.code)")
    }

    @Test func aPropertyWithoutAnEntryGetsTheSameAsciiNameAtTheDeclarationAndTheUse() throws {
        let run = try Self.convert([Self.noEntry])
        defer { run.remove() }
        let integers = Self.propertyNames(run.code, ofType: "״גאַנץ")
        let name = try #require(integers.first, "no `var <name>: ״גאַנץ`\n\(run.code)")
        #expect(integers.count == 1)
        #expect(Self.isIdentifier(name), "\(name)")
        Self.expectContains(run.code, ["return ז.\(name)\n"])
        Self.expectAbsent(run.code, ["פּרײַז"])
        let strings = Self.propertyNames(run.code, ofType: "״שטריקל")
        #expect(strings.count == 1 && strings.allSatisfy(Self.isIdentifier), "\(strings)")
        Self.expectAbsent(run.code, ["שם־אַרטיקל"])
    }

    /// Book has `טיטל` (an entry) and `זײַט־צאָל` (none): the English one is exact, the other an identifier.
    @Test func aClassWithSomeEntriesAndSomeNotMixesTheTwo() throws {
        let run = try Self.program("")
        defer { run.remove() }
        let integers = Self.propertyNames(run.code, ofType: "״גאַנץ")
        #expect(integers.count == 1 && integers.allSatisfy(Self.isIdentifier), "\(integers)\n\(run.code)")
        Self.expectContains(run.code, ["    var title: ״שטריקל\n"])
        Self.expectAbsent(run.code, ["זײַט־צאָל"])
    }

    /// Without any names table every name has the fixed spelling; it is a valid identifier and the same everywhere.
    @Test func withoutANamesTableEveryNameGetsAnAsciiSpelling() throws {
        let run = try Self.program("פֿונקציע א(ס: ״בוך) -> ״שטריקל {\n    צוריק ס.טיטל\n}\n", names: false)
        defer { run.remove() }
        Self.expectSucceeded(run)
        let book = try #require(Self.aliasTarget(run.code, "״בוך"), "\(run.code)")
        let author = try #require(Self.aliasTarget(run.code, "״מחבר"), "\(run.code)")
        #expect(Self.isIdentifier(book) && Self.isIdentifier(author) && book != author, "\(book) \(author)")
        Self.expectContains(run.code, ["final class \(book) {", "func א(ס: \(book)) -> ״שטריקל {"])
        let strings = Self.propertyNames(run.code, ofType: "״שטריקל")
        let titleName = try #require(strings.first, "\(run.code)")
        #expect(Self.isIdentifier(titleName))
        Self.expectContains(run.code, ["return ס.\(titleName)\n"])
        Self.expectAbsent(run.code, ["טיטל", "נאָמען", "ביכער"])
    }

    static let lookAlikes = """
        אימפּאָרט ״גיך־דאַטן
        @״מאָדעל
        ענדגילטיק קלאַס ״קוואַל {
            באַשטימען נאָמען: ״גאַנץ
            באַשטימען נאמען: ״גאַנץ
            באַשטימען א־ב: ״גאַנץ
            באַשטימען אב: ״גאַנץ
        }
        @״מאָדעל
        ענדגילטיק קלאַס ״קוול {
            באַשטימען נאָמען: ״גאַנץ
        }

        """

    /// Two different Yiddish names never give one ASCII name (spellings that differ in a point or a maqaf only).
    @Test func differentYiddishNamesGiveDifferentAsciiNames() throws {
        let run = try Self.convert([Self.lookAlikes], names: false)
        defer { run.remove() }
        let properties = Self.propertyNames(run.code, ofType: "״גאַנץ")
        #expect(properties.count == 5, "\(properties)\n\(run.code)")
        // within the first class the four are different; the fifth belongs to another class and may repeat one
        #expect(Set(properties.prefix(4)).count == 4, "\(properties)")
        #expect(properties.allSatisfy(Self.isIdentifier), "\(properties)")
        let a = try #require(Self.aliasTarget(run.code, "״קוואַל"))
        let b = try #require(Self.aliasTarget(run.code, "״קוול"))
        #expect(a != b && Self.isIdentifier(a) && Self.isIdentifier(b), "\(a) \(b)")
    }

    @Test func theSpellingIsTheSameOnEveryRun() throws {
        let first = try Self.convert([Self.lookAlikes + "\n" + Self.noEntry], names: false)
        let second = try Self.convert([Self.lookAlikes + "\n" + Self.noEntry], names: false)
        defer { first.remove(); second.remove() }
        func body(_ run: Run) -> String { run.code.split(separator: "\n", omittingEmptySubsequences: false).dropFirst().joined(separator: "\n") }
        #expect(!body(first).isEmpty)
        expectBytes(body(first), body(second), "two runs")
        #expect(Self.propertyNames(first.code, ofType: "״גאַנץ").allSatisfy(Self.isIdentifier))
    }

    // MARK: 9. The round trip

    static let roundTripProgram = Self.prelude + "\n" + Self.plan + """

        @״מאָדעל
        ענדגילטיק קלאַס ״זאַך {
            @״אַטריבוט(.אײנציקאַרטיק) באַשטימען פּרײַז: ״גאַנץ
            @״דורכגײענדיק באַשטימען ציטירט: ״בול = פֿאַלש
            שאַפֿן(פּרײַז: ״גאַנץ) {
                זיך.פּרײַז = פּרײַז
            }
            פֿונקציע גרױס() -> ״גאַנץ {
                צוריק פּרײַז
            }
        }
        פֿאַרלענגערונג ״בוך {
            באַשטימען קורץ: ״שטריקל {
                טיטל
            }
        }
        פֿונקציע א(ס: ״בוך, פּ: ״פּלאַן, ז: ״זאַך) -> ״שטריקל {
            לאָז ק = /״בוך.מחבר.נאָמען
            לאָז פ = #״פּרעדיקאַט<״בוך> { ב אין ב.טיטל == פּ.טיטל }
            לאָז ב = ״ברענגען־באַשרײַבער<״בוך>(סאָרטירן־דורך: [״סאָרטירן־באַשרײַבער(/״בוך.טיטל)])
            לאָז ס2 = ״סכעמע([״מחבר.זיך, ״בוך.זיך, ״זאַך.זיך])
            צוריק ס.טיטל + ז.פּרײַז.מאַכן־טעקסט() + ס.קורץ
        }

        """

    @Test func cToBGivesBackTheModeBFileByteForByteWithTheNamesTable() throws {
        let run = try Self.convert([Self.roundTripProgram])
        defer { run.remove() }
        Self.expectSucceeded(run)
        let back = try Self.roundTrip(run.files[0])
        expectBytes(back, run.files[0].modeB, "B→C→B")
    }

    @Test func cToBGivesBackTheModeBFileByteForByteWithoutANamesTable() throws {
        let run = try Self.convert([Self.roundTripProgram], names: false)
        defer { run.remove() }
        Self.expectSucceeded(run)
        let back = try Self.roundTrip(run.files[0])
        expectBytes(back, run.files[0].modeB, "B→C→B")
    }

    @Test func cToBGivesBackEachFileOfATargetByteForByte() throws {
        let run = try Self.convert([Self.prelude, Self.usageFile])
        defer { run.remove() }
        for file in run.files { expectBytes(try Self.roundTrip(file), file.modeB, "B→C→B \(file.path.lastPathComponent)") }
    }

    /// Control: the formatter and `gikh verify` have no problem with the file (Mode B is unchanged).
    @Test func verifyHasNothingToReportOnTheProgram() throws {
        let text = try Self.formatted(Self.roundTripProgram)
        let verifier = Verifier(keywords: KeywordTable.compiled, spellings: .none, fallbacks: CompiledBibliotek.fallbacks)
        #expect(verifier.verify(text, gikhPath: "/fixtures/t0214.gikh").map(\.message) == [])
    }

    // MARK: 10. The fallback report

    /// Control (green at the head, must stay): the renames are not rows of the ordinary classes. Those rows are the
    /// macro rows of the attributes and nothing about a model or property name.
    @Test func theRenamesAreNotCountedAsOrdinaryFallbacks() throws {
        let run = try Self.program("")
        defer { run.remove() }
        let names: Set<String> = ["״מחבר", "״בוך", "נאָמען", "ביכער", "טיטל", "מחבר", "זײַט־צאָל", "Author", "Book", "name", "books", "title", "author"]
        let ordinary = run.rows.filter { Self.ordinaryClasses.contains($0[3]) }
        #expect(ordinary.map { $0[3] + " " + $0[5] } == ["macro Relationship", "macro deleteRule", "macro-argument cascade", "macro inverse"], "\(run.report)")
        #expect(ordinary.allSatisfy { !names.contains($0[5]) && !names.contains($0[6]) }, "\(run.report)")
    }

    /// The class's label is the implementer's; the property is that the renames are reported at all, each Yiddish name in
    /// the Mode B column of a row whose class is not one of the existing ones.
    @Test func theRenamesAreReportedUnderTheirOwnClass() throws {
        let run = try Self.program("")
        defer { run.remove() }
        let own = run.rows.filter { !Self.ordinaryClasses.contains($0[3]) }
        for name in ["״מחבר", "״בוך", "נאָמען", "ביכער", "טיטל", "מחבר", "זײַט־צאָל"] {
            #expect(own.contains { $0[6] == name }, "no row of its own class for \(name)\n\(run.report)")
        }
        #expect(Set(own.map { $0[3] }).count == 1, "the renames are reported under one class: \(Set(own.map { $0[3] }))")
    }

    // MARK: 11. The example program

    static func exampleFiles() throws -> [String] {
        let directory = fixtures.appending(path: "example")
        return try FileManager.default.contentsOfDirectory(atPath: directory.path).filter { $0.hasSuffix(".gikh") }.sorted()
    }

    /// The swiftdata example, as it was when the task was written (a copy; Examples/ is not read). Every model class and
    /// stored property of Models.gikh is ASCII in Mode C, and each Yiddish model name stands in an alias only. The
    /// English names the lexicon gives are the implementer's reading of "names table"; only ASCII is asserted.
    @Test func theSwiftDataExampleHasNoYiddishModelNameLeftInModeC() throws {
        let root = try W08R.temporaryDirectory("t0214-example")
        defer { try? FileManager.default.removeItem(at: root) }
        let names = try Self.exampleFiles()
        try FileManager.default.createDirectory(at: root.appending(path: "in"), withIntermediateDirectories: true)
        for name in names {
            try FileManager.default.copyItem(
                at: Self.fixtures.appending(path: "example/\(name)"), to: root.appending(path: "in/\(name)"))
        }
        try FileManager.default.createDirectory(at: root.appending(path: "proj"), withIntermediateDirectories: true)
        try FileManager.default.copyItem(
            at: Self.fixtures.appending(path: "example/לעקסיקאן.yaml"), to: root.appending(path: "proj/לעקסיקאן.yaml"))
        let arguments =
            ["to-hybrid"] + names.map { root.appending(path: "in/\($0)").path }
            + ["-o", root.appending(path: "out").path, "--project", root.appending(path: "proj").path, "--module", "Library"]
        let result = try W08R.run(try W08R.gikhExecutable(), arguments, in: root)
        #expect(result.status == 0, "\(result)")
        var all = ""
        for name in names {
            let stem = String(name.dropLast(".gikh".count))
            all += try String(contentsOf: root.appending(path: "out/\(stem).swift"), encoding: .utf8)
        }
        for model in ["״מחבר", "״בוך", "״עטיקעט"] {
            #expect(Self.occurrences(all, model) == 1, "\(model) must stand in its alias only\n")
            let target = try #require(Self.aliasTarget(all, model), "no alias for \(model)")
            #expect(Self.isIdentifier(target), "\(target)")
        }
        let models = try String(contentsOf: root.appending(path: "out/Models.swift"), encoding: .utf8)
        let strings = Self.propertyNames(models, ofType: "״שטריקל") + Self.propertyNames(models, ofType: "״גאַנץ")
        #expect(strings.count >= 5 && strings.allSatisfy(Self.isIdentifier), "\(strings)")
    }

    /// Every file of the example comes back as it was, byte for byte (the example is formatted).
    @Test func theSwiftDataExampleRoundTripsByteForByte() throws {
        let sources = try Self.exampleFiles().map {
            try String(contentsOf: Self.fixtures.appending(path: "example/\($0)"), encoding: .utf8)
        }
        let run = try Self.convert(sources)
        defer { run.remove() }
        Self.expectSucceeded(run)
        for file in run.files { expectBytes(try Self.roundTrip(file), file.modeB, "B→C→B \(file.path.lastPathComponent)") }
    }
}
