// Task 0214 (tests first; report: evidence/W09/0214-tests-report.md): B→C and SwiftData's `@״מאָדעל` (D-0179, the
// "forwarder" design). Core Data aborts on a non-ASCII entity or attribute name, so in Mode C
//  * the model class has an ASCII name, and a `typealias <Yiddish> = <ASCII>` stands for it;
//  * each persisted stored property is declared with the ASCII name and, ON THE SAME LINE after it, a computed forwarder
//    with the Yiddish name:  `var title: ״שטריקל; var טיטל: ״שטריקל { get { title } set { title = newValue } }`;
//  * ordinary member access, initializer calls, labels and key paths outside SwiftData keep the Yiddish name (they go
//    through the alias and the forwarder), because a syntactic transpiler cannot tell a model's property from a
//    same-named property of another type (the example's tuple label `אײַנטראָג.מחבר`);
//  * only what SwiftData reads by name is written with the ASCII name: member names inside `#״פּרעדיקאַט` bodies, key
//    paths of `״סאָרטירן־באַשרײַבער` / `@״אָנפֿרעג(סאָרטירן:/פֿילטרירן:)` / `@Relationship(inverse:)`, and the assignments
//    `זיך.<property> = …` in the model's own initializer (a forwarder cannot be assigned before all stored properties
//    are initialised).
// Mode C has as many lines as Mode B (plus the `#sourceLocation` line); C→B turns it all back, byte for byte.
// The probe that settles the design (compiles under @Model, store in memory and on disk, write through the forwarder,
// observation fires, a predicate or sort key path with the forwarder aborts at run time, the init refuses a forwarder
// before initialisation): evidence/W09/0214-tests-report.md.
//
// How the tests call B→C: through the `gikh` executable of this build, `gikh to-hybrid <files> -o <dir> [--project <dir>
// --module Library] --fallback-report <tsv>` (the project's names table, `לעקסיקאן.yaml`, reaches B→C only that way);
// C→B in process (`CToB.transpile` with the `.gikhmap` the command wrote).
//
// Pinned about names: with an entry in the names table (Tests/Fixtures/T0214/proj, namespace `Library`) the English name,
// exactly. Without: an ASCII, non-keyword Swift identifier, the same at the declaration and every renamed use, different
// for different Yiddish names, the same on every run. Which spelling: not pinned. Not pinned: whether a TYPE spelled in a
// renamed key path or generic argument is the ASCII name or the alias (`{B}` and `{A}` in a fragment stand for either,
// consistently within the fragment), where the alias stands, the class label of report rows.
//
// RED at the base. GREEN controls: the negatives on their own (nothing is renamed at the base), the round trip, `Verifier`,
// the report's ordinary rows. Fixtures: Tests/Fixtures/T0214/ (proj = the names table, example = a copy of
// Examples/swiftdata/Sources). End to end: scripts/w09/t0214-store.sh.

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

    static let usageFile = """
        אימפּאָרט ״גיך־דאַטן
        פֿונקציע א(ס: ״בוך) -> ״שטריקל {
            לאָז ק = /״בוך.טיטל
            לאָז פ = #״פּרעדיקאַט<״בוך> { ב אין ב.טיטל == ס.טיטל }
            צוריק ס.מחבר?.נאָמען ?? ⁨""⁩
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
            // `;` ends the type too: the stored property's line goes on with its forwarder (`var x: T; var y: T {…}`).
            if String(after.prefix { !$0.isWhitespace && $0 != "=" && $0 != ";" }) == type { result.append(name) }
        }
        return result
    }

    /// The ASCII name declared before the forwarder `var <yiddish>:` on the same line, or nil.
    static func asciiOf(_ code: String, forwarder yiddish: String) -> String? {
        for line in code.split(separator: "\n") where line.contains("; var \(yiddish): ") {
            let trimmed = line.drop { $0 == " " }
            guard let range = trimmed.range(of: "var ") else { continue }
            let rest = trimmed[range.upperBound...]
            if let colon = rest.firstIndex(of: ":") { return String(rest[..<colon]) }
        }
        return nil
    }

    static func roundTrip(_ file: Converted) throws -> String {
        let map = try SourceMap.parse(file.map)
        return try CToB.transpile(file.code, sourceMap: map, keywords: KeywordTable.compiled)
    }

    /// Expands `{B}` and `{A}` in a fragment to the ASCII class or its Yiddish alias (the same in the whole fragment) and
    /// expects one of the two spellings in `code`.
    static func expectEither(
        _ code: String, _ fragments: [String], sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        for fragment in fragments {
            let ascii = fragment.replacingOccurrences(of: "{B}", with: "Book").replacingOccurrences(of: "{A}", with: "Author")
            let yiddish = fragment.replacingOccurrences(of: "{B}", with: "״בוך").replacingOccurrences(of: "{A}", with: "״מחבר")
            #expect(
                contains(code, ascii) || contains(code, yiddish), "Mode C lacks: \(ascii)\n  or: \(yiddish)\n--- Mode C\n\(code)",
                sourceLocation: sourceLocation)
        }
    }

    static func lineCount(_ text: String) -> Int { text.reduce(0) { $0 + ($1 == "\n" ? 1 : 0) } }

    /// `var <ascii>: <type>; var <yiddish>: <type> { get { <ascii> } set { <ascii> = newValue } }`
    static func forwarded(_ ascii: String, _ yiddish: String, _ type: String) -> String {
        "var \(ascii): \(type); var \(yiddish): \(type) { get { \(ascii) } set { \(ascii) = newValue } }"
    }

    // MARK: 1. Declarations (with an entry in the names table)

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

    @Test func aStoredPropertyIsDeclaredWithItsEnglishNameAndAForwarderOnTheSameLine() throws {
        let run = try Self.program("")
        defer { run.remove() }
        Self.expectContains(
            run.code, ["    " + Self.forwarded("name", "נאָמען", "״שטריקל") + "\n", "    " + Self.forwarded("title", "טיטל", "״שטריקל") + "\n"])
    }

    @Test func anOptionalModelPropertyGetsAForwarderOfTheSameType() throws {
        let run = try Self.program("")
        defer { run.remove() }
        Self.expectEither(run.code, ["    var author: {A}?; var מחבר: {A}? { get { author } set { author = newValue } }\n"])
    }

    @Test func aStoredPropertyUnderAnAttributeKeepsTheAttributeOnTheEnglishDeclaration() throws {
        let run = try Self.convert([
            "אימפּאָרט ״גיך־דאַטן\n@״מאָדעל\nענדגילטיק קלאַס ״מחבר {\n    @״אַטריבוט(.אײנציקאַרטיק) באַשטימען נאָמען: ״שטריקל\n}\n"
        ])
        defer { run.remove() }
        Self.expectContains(run.code, ["    @Attribute(.unique) " + Self.forwarded("name", "נאָמען", "״שטריקל") + "\n"])
    }

    @Test func aRelationshipPropertyGetsAnArrayForwarderAndAnEnglishInverse() throws {
        let run = try Self.program("")
        defer { run.remove() }
        Self.expectEither(
            run.code,
            [
                "    @Relationship(deleteRule: .cascade, inverse: \\{B}.author) var books: [{B}] = []; var ביכער: [{B}] { get { books } set { books = newValue } }\n"
            ])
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
        Self.expectEither(run.code, ["@Relationship(deleteRule: .nullify, inverse: \\{A}.books) var author: {A}?; var מחבר: {A}? {"])
    }

    @Test func modeCHasTheLinesOfModeB() throws {
        let run = try Self.program("פֿונקציע א(ס: ״בוך) -> ״שטריקל {\n    צוריק ס.טיטל\n}\n")
        defer { run.remove() }
        // the `#sourceLocation` line is the one extra line
        #expect(Self.lineCount(run.code) == Self.lineCount(run.files[0].modeB) + 1, "\(run.code)")
        #expect(Self.contains(run.code, "var title"), "(the declaration is rewritten)\n\(run.code)")
    }

    @Test func theInitializerAssignsTheEnglishPropertyAndTheParameterKeepsItsName() throws {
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
        Self.expectContains(run.code, ["    init(טיטל: ״שטריקל) {\n        self.title = טיטל\n"])
    }

    // MARK: 2. Renamed: what SwiftData reads by name

    @Test func aPredicateBodyUsesTheEnglishMember() throws {
        let run = try Self.program("לאָז פ = #״פּרעדיקאַט<״בוך> { ב אין ב.טיטל == ⁨\"x\"⁩ }\n")
        defer { run.remove() }
        Self.expectEither(run.code, ["let פ = #״פּרעדיקאַט<{B}> { ב in ב.title == \"x\" }"])
    }

    @Test func aPredicateBodyFollowsARelationshipInEnglish() throws {
        let run = try Self.program("לאָז פ = #״פּרעדיקאַט<״בוך> { ב אין ב.מחבר?.נאָמען == ⁨\"x\"⁩ }\n")
        defer { run.remove() }
        Self.expectEither(run.code, ["{ ב in ב.author?.name == \"x\" }"])
    }

    /// A captured value's member inside the body is read by the macro too.
    @Test func aCapturedValuesMemberInsideAPredicateBodyIsEnglish() throws {
        let run = try Self.program("פֿונקציע א(ס: ״בוך) {\n    לאָז פ = #״פּרעדיקאַט<״בוך> { ב אין ב.טיטל == ס.טיטל }\n}\n")
        defer { run.remove() }
        Self.expectEither(run.code, ["{ ב in ב.title == ס.title }"])
    }

    @Test func aSortDescriptorKeyPathIsEnglish() throws {
        let run = try Self.program("לאָז ס = ״סאָרטירן־באַשרײַבער(/״בוך.טיטל)\n")
        defer { run.remove() }
        Self.expectEither(run.code, ["\\{B}.title)"])
        Self.expectAbsent(run.code, [".טיטל"])
    }

    @Test func aKeyPathThroughARelationshipInASortDescriptorIsEnglishAtEveryComponent() throws {
        let run = try Self.program("לאָז ס = ״סאָרטירן־באַשרײַבער(/״בוך.מחבר.נאָמען)\n")
        defer { run.remove() }
        Self.expectEither(run.code, ["\\{B}.author.name)"])
    }

    @Test func aFetchDescriptorsSortKeyPathIsEnglish() throws {
        let modeB = "לאָז ב = ״ברענגען־באַשרײַבער<״בוך>(סאָרטירן־דורך: [״סאָרטירן־באַשרײַבער(/״בוך.טיטל)])\n"
        let run = try Self.program(modeB)
        defer { run.remove() }
        Self.expectEither(run.code, ["\\{B}.title)"])
    }

    @Test func aQuerySortKeyPathIsEnglish() throws {
        let run = try Self.program("@״אָנפֿרעג(סאָרטירן: /״בוך.טיטל) פּריװאַט באַשטימען ביכער־ליסטע: [״בוך]\n")
        defer { run.remove() }
        Self.expectEither(run.code, ["@״אָנפֿרעג(סאָרטירן: \\{B}.title) private var ביכער־ליסטע: [{B}]"])
    }

    @Test func aQueryFilterPredicateIsEnglish() throws {
        let modeB = "@״אָנפֿרעג(פֿילטרירן: #״פּרעדיקאַט<״בוך> { ב אין ב.טיטל == ⁨\"x\"⁩ }) פּריװאַט באַשטימען ביכער־ליסטע: [״בוך]\n"
        let run = try Self.program(modeB)
        defer { run.remove() }
        Self.expectEither(run.code, ["{ ב in ב.title == \"x\" }) private var ביכער־ליסטע: [{B}]"])
    }

    /// Across files: the predicate and the key path in file 2 name members of the model declared in file 1.
    @Test func thePredicateAndTheSortKeyPathInAnotherFileAreEnglish() throws {
        let other = """
            אימפּאָרט ״גיך־דאַטן
            פֿונקציע א() {
                לאָז פ = #״פּרעדיקאַט<״בוך> { ב אין ב.טיטל == ⁨"x"⁩ }
                לאָז ס = ״סאָרטירן־באַשרײַבער(/״בוך.מחבר.נאָמען)
            }

            """
        let run = try Self.convert([Self.prelude, other])
        defer { run.remove() }
        Self.expectEither(run.files[1].code, ["{ ב in ב.title == \"x\" }", "\\{B}.author.name)"])
    }

    // MARK: 3. Not renamed: they go through the alias and the forwarder

    @Test func anOrdinaryMemberAccessKeepsTheYiddishName() throws {
        let run = try Self.program("פֿונקציע א(ס: ״בוך) -> ״שטריקל {\n    צוריק ס.טיטל\n}\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["return ס.טיטל\n"])
        Self.expectAbsent(run.code, ["ס.title"])
    }

    @Test func aChainedMemberAccessAndAnAssignmentKeepTheYiddishNames() throws {
        let run = try Self.program("פֿונקציע א(ס: ״בוך) {\n    ס.מחבר?.נאָמען = ⁨\"x\"⁩\n    ס.טיטל = ⁨\"y\"⁩\n}\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["ס.מחבר?.נאָמען = \"x\"\n", "ס.טיטל = \"y\"\n"])
    }

    @Test func aBareUseInsideTheClassItselfKeepsTheYiddishName() throws {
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
        Self.expectContains(run.code, ["func קורצער() -> ״שטריקל {\n        return טיטל\n    }"])
    }

    @Test func anInitializerCallAndItsLabelsKeepTheirYiddishNames() throws {
        let run = try Self.program("פֿונקציע א() -> ״בוך {\n    צוריק ״בוך(טיטל: ⁨\"x\"⁩)\n}\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["return ״בוך(טיטל: \"x\")"])
    }

    @Test func aKeyPathOutsideSwiftDataKeepsTheYiddishNames() throws {
        let run = try Self.program("לאָז ק = /״בוך.טיטל\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["let ק = \\״בוך.טיטל"])
    }

    @Test func aTupleLabelWithTheNameOfAPropertyIsUntouched() throws {
        let modeB = "לאָז ת = (טיטל: ⁨\"t\"⁩, מחבר: ⁨\"m\"⁩)\nלאָז ד = ת.טיטל + ת.מחבר\n"
        let run = try Self.program(modeB)
        defer { run.remove() }
        Self.expectContains(run.code, ["let ת = (טיטל: \"t\", מחבר: \"m\")", "let ד = ת.טיטל + ת.מחבר"])
    }

    @Test func aTransientPropertyIsDeclaredAsItWasWithNoForwarder() throws {
        let modeB = "אימפּאָרט ״גיך־דאַטן\n@״מאָדעל\nענדגילטיק קלאַס ״בוך {\n    @״דורכגײענדיק באַשטימען ציטירט: ״בול = פֿאַלש\n}\nפֿונקציע א(ס: ״בוך) -> ״בול {\n    צוריק ס.ציטירט\n}\n"
        let run = try Self.convert([modeB])
        defer { run.remove() }
        Self.expectContains(run.code, ["    @Transient var ציטירט: ״בול = false\n", "return ס.ציטירט"])
    }

    @Test func aComputedPropertyAndAMethodKeepTheirNames() throws {
        let modeB = "פֿאַרלענגערונג ״בוך {\n    באַשטימען קורץ: ״שטריקל {\n        טיטל\n    }\n    פֿונקציע מאַכן־קורץ() { }\n}\n"
        let run = try Self.program(modeB)
        defer { run.remove() }
        Self.expectContains(run.code, ["    var קורץ: ״שטריקל {\n        טיטל\n    }\n", "func מאַכן־קורץ() { }"])
    }

    @Test func aLocalVariableWithTheNameOfAPropertyKeepsItsName() throws {
        let run = try Self.program("פֿונקציע א() -> ״שטריקל {\n    לאָז טיטל = ⁨\"x\"⁩\n    צוריק טיטל\n}\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["let טיטל = \"x\"\n    return טיטל\n"])
    }

    @Test func aStringAndACommentAreNotRewritten() throws {
        let run = try Self.program("// ״בוך טיטל\nלאָז ט = ⁨\"״בוך טיטל\"⁩\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["// ״בוך טיטל\n", "let ט = \"״בוך טיטל\""])
    }

    /// A class without the macro keeps everything; so does a same-named property used in a predicate-free place.
    @Test func aClassWithoutTheMacroIsUnchanged() throws {
        let run = try Self.program(Self.plan + "\nפֿונקציע א(פּ: ״פּלאַן) -> ״שטריקל {\n    צוריק פּ.טיטל\n}\n")
        defer { run.remove() }
        Self.expectContains(run.code, ["final class ״פּלאַן {\n    var טיטל: ״שטריקל = \"\"\n}", "return פּ.טיטל"])
        Self.expectAbsent(run.code, ["typealias ״פּלאַן"])
    }

    @Test func theUsesInAnotherFileKeepTheYiddishNames() throws {
        let other = """
            אימפּאָרט ״גיך־דאַטן
            פֿונקציע א(ס: ״בוך, פּ: ״פּלאַן) -> ״שטריקל {
                צוריק ס.טיטל + פּ.טיטל + ס.מחבר?.נאָמען
            }

            """
        let run = try Self.convert([Self.prelude + "\n" + Self.plan, other])
        defer { run.remove() }
        Self.expectContains(run.files[1].code, ["return ס.טיטל + פּ.טיטל + ס.מחבר?.נאָמען"])
    }

    /// The model's own declaration is renamed in the same program in which the others are not.
    @Test func theSameNamedPropertyOfANonModelIsDeclaredAsItWasWhileTheModelsIsRenamed() throws {
        let run = try Self.program(Self.plan)
        defer { run.remove() }
        Self.expectContains(run.code, ["    var טיטל: ״שטריקל = \"\"\n", "    " + Self.forwarded("title", "טיטל", "״שטריקל") + "\n"])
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
            לאָז פ = #״פּרעדיקאַט<״זאַך> { ז אין ז.פּרײַז > 0 }
            צוריק ז.פּרײַז
        }

        """

    @Test func aModelWithoutAnEntryGetsAnAsciiNameAndAnAlias() throws {
        let run = try Self.convert([Self.noEntry])
        defer { run.remove() }
        let target = try #require(Self.aliasTarget(run.code, "״זאַך"), "no typealias for ״זאַך\n\(run.code)")
        #expect(Self.isIdentifier(target), "\(target)")
        Self.expectContains(run.code, ["@״מאָדעל\nfinal class \(target) {"])
    }

    @Test func aPropertyWithoutAnEntryGetsTheSameAsciiNameAtTheDeclarationAndTheUse() throws {
        let run = try Self.convert([Self.noEntry])
        defer { run.remove() }
        let name = try #require(Self.asciiOf(run.code, forwarder: "פּרײַז"), "no forwarder `var פּרײַז` after an ASCII property\n\(run.code)")
        #expect(Self.isIdentifier(name), "\(name)")
        Self.expectContains(run.code, ["    " + Self.forwarded(name, "פּרײַז", "״גאַנץ") + "\n", "return ז.פּרײַז\n", "{ ז in ז.\(name) > 0 }"])
        let other = try #require(Self.asciiOf(run.code, forwarder: "שם־אַרטיקל"), "\(run.code)")
        #expect(Self.isIdentifier(other) && other != name, "\(other)")
    }

    /// Book has `טיטל` (an entry) and `זײַט־צאָל` (none): the English one is exact, the other an identifier.
    @Test func aClassWithSomeEntriesAndSomeNotMixesTheTwo() throws {
        let run = try Self.program("")
        defer { run.remove() }
        let pages = try #require(Self.asciiOf(run.code, forwarder: "זײַט־צאָל"), "\(run.code)")
        #expect(Self.isIdentifier(pages), "\(pages)")
        Self.expectContains(run.code, ["    " + Self.forwarded(pages, "זײַט־צאָל", "״גאַנץ") + "\n", "    " + Self.forwarded("title", "טיטל", "״שטריקל") + "\n"])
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
        let titleName = try #require(Self.asciiOf(run.code, forwarder: "טיטל"), "\(run.code)")
        #expect(Self.isIdentifier(titleName))
        Self.expectContains(run.code, ["    " + Self.forwarded(titleName, "טיטל", "״שטריקל") + "\n", "return ס.טיטל\n"])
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
        #expect(Self.occurrences(run.code, "; var ") == 5, "one forwarder per property\n\(run.code)")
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
            let target = try #require(Self.aliasTarget(all, model), "no alias for \(model)")
            #expect(Self.isIdentifier(target), "\(target)")
        }
        let models = try String(contentsOf: root.appending(path: "out/Models.swift"), encoding: .utf8)
        // Only declarations that do not open a body: the enum's computed `טיטל {` keeps its name.
        let stored = models.split(separator: "\n").filter { !$0.hasSuffix("{") }.joined(separator: "\n")
        let strings = Self.propertyNames(stored, ofType: "״שטריקל") + Self.propertyNames(stored, ofType: "״גאַנץ")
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
