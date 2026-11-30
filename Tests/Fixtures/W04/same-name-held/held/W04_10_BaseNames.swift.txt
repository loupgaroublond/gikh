// HELD (task 0016): not compiled until `GikhCore.GikhBaseNames` exists. To activate, copy this file
// unchanged to Tests/GikhCoreTests/W04_10_BaseNames.swift (a lock change, recorded with the fix).
// Report: evidence/W04/0016-tests-report.md.
//
// Task 0016 / D-0067: a target whose `.gikh` files include two with the same base name is refused
// with one error naming them all, and nothing is generated for it. Base names are compared after
// canonical decomposition and case folding (the generated `<base name>.swift` files share one
// work directory, and macOS volumes are by default insensitive to case and normalization). The
// stem `_GikhImplicitImports` in any case is refused. Generated names stay `<base name>.swift`.
//
// Assumed declarations (Sources/GikhCore/GikhBaseNames.swift, byte-identical to
// Plugins/GikhPlugin/GikhBaseNames.swift, which the plugin uses because it cannot import GikhCore;
// W04.10.sh compares the two files):
//
//     public enum GikhBaseNameProblem: Hashable, Sendable, CustomStringConvertible {
//         case sameBaseName([String])   // the clashing paths, as given, in input order
//         case reservedName(String)     // a path whose stem is _GikhImplicitImports in some case
//         public var description: String
//     }
//     public enum GikhBaseNames {
//         /// Ordered by the input position of each problem's first path; empty when all is well.
//         public static func problems(inGikhFiles paths: [String]) -> [GikhBaseNameProblem]
//     }
//
// Paths and messages are compared by scalars (fingerprints), never with `String ==`.

import Testing
import GikhCore

@Suite struct W04_10_BaseNames {

    private static func render(_ p: GikhBaseNameProblem) -> String {
        switch p {
        case .sameBaseName(let paths): return "same(\(paths.map(hexScalars).joined(separator: " | ")))"
        case .reservedName(let path): return "reserved(\(hexScalars(path)))"
        }
    }

    private static func problems(_ paths: [String]) -> [String] {
        GikhBaseNames.problems(inGikhFiles: paths).map(render)
    }

    private static func same(_ paths: String...) -> String { render(.sameBaseName(paths)) }
    private static func reserved(_ path: String) -> String { render(.reservedName(path)) }

    struct Case: Sendable, CustomTestStringConvertible {
        let label: String
        let paths: [String]
        let expected: [GikhBaseNameProblem]
        var testDescription: String { label }
    }

    // MARK: Targets that build

    static let fine: [Case] = [
        Case(label: "different base names in nested folders", paths: [
            "/t/main.gikh", "/t/A/x.gikh", "/t/B/y.gikh", "/t/\u{05F4}טייל\u{05BE}ב/אינעווייניק/z.gikh",
        ], expected: []),
        Case(label: "one file", paths: ["/t/main.gikh"], expected: []),
        Case(label: "no file", paths: [], expected: []),
        Case(label: "a stem that is a prefix of another", paths: ["/t/A/x.gikh", "/t/B/xx.gikh", "/t/C/x.y.gikh"], expected: []),
        Case(label: "a pointed and an unpointed letter differ", paths: ["/t/A/\u{05D1}.gikh", "/t/B/\u{05D1}\u{05BC}.gikh"], expected: []),
        Case(label: "two different marks differ", paths: ["/t/A/\u{05D0}\u{05B7}.gikh", "/t/B/\u{05D0}\u{05B8}.gikh"], expected: []),
        Case(label: "folder names do not matter", paths: ["/t/x/a.gikh", "/t/X/b.gikh", "/t/x.gikh/c.gikh"], expected: []),
        Case(label: "names close to the reserved one", paths: [
            "/t/_GikhImplicitImport.gikh", "/t/x_GikhImplicitImports.gikh", "/t/_GikhImplicitImports/x.gikh",
        ], expected: []),
    ]

    @Test(arguments: fine)
    func aTargetWhoseBaseNamesDifferHasNoProblem(_ c: Case) {
        #expect(Self.problems(c.paths) == [], "\(c.label)")
    }

    // MARK: Same base names

    @Test func twoFilesWithOneBaseNameInDifferentFoldersAreOneProblem() {
        #expect(
            Self.problems(["/t/main.gikh", "/t/A/x.gikh", "/t/B/x.gikh"])
                == [Self.same("/t/A/x.gikh", "/t/B/x.gikh")])
    }

    @Test func aFileInTheTargetDirectoryAndANestedOneClash() {
        #expect(Self.problems(["/t/x.gikh", "/t/A/B/x.gikh"]) == [Self.same("/t/x.gikh", "/t/A/B/x.gikh")])
    }

    @Test func threeFilesWithOneBaseNameAreOneProblemNamingAllThree() {
        #expect(
            Self.problems(["/t/C/x.gikh", "/t/main.gikh", "/t/A/x.gikh", "/t/B/x.gikh"])
                == [Self.same("/t/C/x.gikh", "/t/A/x.gikh", "/t/B/x.gikh")])
    }

    @Test func caseDoesNotMakeBaseNamesDifferent() {
        #expect(Self.problems(["/t/A/x.gikh", "/t/B/X.gikh"]) == [Self.same("/t/A/x.gikh", "/t/B/X.gikh")])
        #expect(
            Self.problems(["/t/A/Main.gikh", "/t/B/MAIN.gikh", "/t/C/main.gikh"])
                == [Self.same("/t/A/Main.gikh", "/t/B/MAIN.gikh", "/t/C/main.gikh")])
        #expect(Self.problems(["/t/A/a.B.gikh", "/t/B/A.b.gikh"]) == [Self.same("/t/A/a.B.gikh", "/t/B/A.b.gikh")])
        #expect(
            Self.problems(["/t/A/\u{00C9}.gikh", "/t/B/\u{00E9}.gikh"])
                == [Self.same("/t/A/\u{00C9}.gikh", "/t/B/\u{00E9}.gikh")])
    }

    @Test func normalizationDoesNotMakeBaseNamesDifferent() {
        // NFC and NFD of one Latin name; two orders of the same Hebrew marks; a presentation form
        // and its canonical decomposition. The paths come back exactly as given.
        #expect(
            Self.problems(["/t/A/\u{00E9}.gikh", "/t/B/e\u{0301}.gikh"])
                == [Self.same("/t/A/\u{00E9}.gikh", "/t/B/e\u{0301}.gikh")])
        #expect(
            Self.problems(["/t/A/\u{05D1}\u{05BC}\u{05B8}ס.gikh", "/t/B/\u{05D1}\u{05B8}\u{05BC}ס.gikh"])
                == [Self.same("/t/A/\u{05D1}\u{05BC}\u{05B8}ס.gikh", "/t/B/\u{05D1}\u{05B8}\u{05BC}ס.gikh")])
        #expect(
            Self.problems(["/t/A/\u{FB31}.gikh", "/t/B/\u{05D1}\u{05BC}.gikh"])
                == [Self.same("/t/A/\u{FB31}.gikh", "/t/B/\u{05D1}\u{05BC}.gikh")])
        #expect(
            Self.problems(["/t/A/E\u{0301}.gikh", "/t/B/\u{00E9}.gikh"])
                == [Self.same("/t/A/E\u{0301}.gikh", "/t/B/\u{00E9}.gikh")])
    }

    @Test func yiddishBaseNamesClashWhenTheyAreTheSame() {
        let name = "\u{05F4}טייל\u{05BE}ב"
        #expect(
            Self.problems(["/t/A/\(name).gikh", "/t/\u{05D1}/\(name).gikh"])
                == [Self.same("/t/A/\(name).gikh", "/t/\u{05D1}/\(name).gikh")])
    }

    @Test func eachGroupIsItsOwnProblemInInputOrder() {
        #expect(
            Self.problems(["/t/A/y.gikh", "/t/A/x.gikh", "/t/B/x.gikh", "/t/main.gikh", "/t/B/y.gikh"])
                == [Self.same("/t/A/y.gikh", "/t/B/y.gikh"), Self.same("/t/A/x.gikh", "/t/B/x.gikh")])
    }

    // MARK: The reserved name

    @Test func theReservedStemIsRefusedInAnyCaseAndAnyFolder() {
        #expect(Self.problems(["/t/_GikhImplicitImports.gikh"]) == [Self.reserved("/t/_GikhImplicitImports.gikh")])
        #expect(Self.problems(["/t/A/_gikhimplicitimports.gikh"]) == [Self.reserved("/t/A/_gikhimplicitimports.gikh")])
        #expect(Self.problems(["/t/_GIKHIMPLICITIMPORTS.gikh"]) == [Self.reserved("/t/_GIKHIMPLICITIMPORTS.gikh")])
        #expect(
            Self.problems(["/t/main.gikh", "/t/A/_GikhImplicitImports.gikh", "/t/B/_gikhImplicitImports.gikh"])
                == [Self.reserved("/t/A/_GikhImplicitImports.gikh"), Self.reserved("/t/B/_gikhImplicitImports.gikh")])
    }

    @Test func reservedAndSameBaseNameProblemsComeInInputOrder() {
        #expect(
            Self.problems(["/t/A/x.gikh", "/t/_GikhImplicitImports.gikh", "/t/B/x.gikh"])
                == [Self.same("/t/A/x.gikh", "/t/B/x.gikh"), Self.reserved("/t/_GikhImplicitImports.gikh")])
        #expect(
            Self.problems(["/t/_GikhImplicitImports.gikh", "/t/A/x.gikh", "/t/B/x.gikh"])
                == [Self.reserved("/t/_GikhImplicitImports.gikh"), Self.same("/t/A/x.gikh", "/t/B/x.gikh")])
    }

    // MARK: The message

    @Test func theMessageNamesEveryFileAndSaysWhy() {
        let paths = ["/t/A/x.gikh", "/t/\u{05F4}טייל\u{05BE}ב/x.gikh"]
        let message = GikhBaseNameProblem.sameBaseName(paths).description
        for path in paths {
            #expect(containsScalars(message, path), "the message does not name \(hexScalars(path)): \(message)")
        }
        #expect(containsScalars(message, "same base name"), "\(message)")
        let reserved = GikhBaseNameProblem.reservedName("/t/A/_gikhimplicitimports.gikh").description
        #expect(containsScalars(reserved, "/t/A/_gikhimplicitimports.gikh") && containsScalars(reserved, "_GikhImplicitImports"), "\(reserved)")
        #expect(!message.unicodeScalars.contains("\n") && !reserved.unicodeScalars.contains("\n"), "a message is one line")
    }

    private func containsScalars(_ haystack: String, _ needle: String) -> Bool {
        let h = Array(haystack.unicodeScalars), n = Array(needle.unicodeScalars)
        guard n.count <= h.count else { return false }
        return (0...(h.count - n.count)).contains { Array(h[$0..<($0 + n.count)]) == n }
    }
}
