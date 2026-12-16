// Task 0183 (D-0139 point 4): the DOCUMENTED LIMITS of the twin. Each test here pins a program whose Mode C
// builds and prints something else than the English: a WRONG result, on record, not a right one.
//
// The class (evidence/W08/0183-twin-report.md §3): (i) a call in a form rule B does not recognise (an implicit
// `.init(…)`, a metatype value), (ii) the English picks the framework's VARIADIC initializer, (iii) an
// initializer of the program with the same labels is applicable but ranked lower. The variadic initializer has
// no Yiddish-labelled wrapper, so the Yiddish-labelled call finds only the program's. And: an initializer
// declared by an ENGLISH module has no twin (probe m5).
//
// How they are pinned (the tests author's choice): the equality with the English output stands inside
// `withKnownIssue`, so the suite passes while the limit holds and FAILS ("known issue was not recorded") the
// day a change lifts it; and the current, wrong output is asserted beside it under the name `limitOutput`, so
// any other change of the outcome (another wrong output, a refusal) is noticed too. Whoever lifts or moves a
// limit changes its test through a lock change and says so in DECISIONS.md.
//
// At c5959250 all five are compile errors (the rejected label), so the suite is red there but for the control.

import Foundation
import Testing

@Suite(.serialized) struct T0183_4_Limits {

    /// The English prints `english`; Mode C builds and prints `limitOutput`, which is wrong.
    static func expectLimit(
        _ name: String, english: String, limitOutput: String, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        precondition(english != limitOutput)
        let outcome = try T0183Programs.run(name, english: english, sourceLocation: sourceLocation)
        withKnownIssue("documented limit of D-0139 point 4: \(name)") {
            #expect(outcome == .printed(english), sourceLocation: sourceLocation)
        }
        #expect(
            outcome == .printed(limitOutput), "\(name): the limit's outcome changed: \(outcome)", sourceLocation: sourceLocation)
    }

    /// h01: `extension Hashable where Self == ModelConfiguration { init(for kind: Item.Type) }`. Calls 1 and 2
    /// (`T(for:)`, `T.init(for:)`) are right; call 3, `let c: T = .init(for: Item.self)`, reaches the
    /// program's initializer (`own`) where the English reaches the framework's.
    @Test func limit_implicitInitWithAnOwnInitializerInAnExtensionOfALibraryProtocol() throws {
        try Self.expectLimit(
            "limit-h01-library-protocol-extension", english: "1 2 3 done", limitOutput: "1 2 3 own done")
    }

    /// x16: two own initializers on `T` (a generic one over a sequence, one with an Optional parameter); the
    /// English picks the framework's variadic for the implicit `.init(for: Item.self)` (call 3).
    @Test func limit_implicitInitWithALowerRankedOwnInitializer() throws {
        try Self.expectLimit(
            "limit-x16-lower-ranked-own", english: "16 1 own seq 2 3 4 own seq 5 own opt done",
            limitOutput: "16 1 own seq 2 3 own opt 4 own seq 5 own opt done")
    }

    /// x18: a protocol of the program with the requirement `init(for:)` and a default `where Self == T`; the
    /// implicit `.init` (call 3).
    @Test func limit_implicitInitWithARequirementAndItsDefault() throws {
        try Self.expectLimit(
            "limit-x18-requirement-default", english: "1 2 default 3 4 default done",
            limitOutput: "1 2 default 3 default 4 default done")
    }

    /// x21: x16's pair. Calls 2 (`T.self.init`) and 3 (`(T)(…)`) are right since D-0139 point 2; call 4 (a
    /// metatype VALUE: `let k = T.self; k.init(for:)`) and call 5 (implicit `.init` on `T?`) are the limit.
    @Test func limit_aMetatypeValueAndAnImplicitInitWithALowerRankedOwnInitializer() throws {
        try Self.expectLimit(
            "limit-x21-unrecognised-forms", english: "1 2 3 4 5 done", limitOutput: "1 2 3 4 own opt 5 own opt done")
    }

    // MARK: Two modules (probe m5)

    /// `Lib` declares `public init(_ name: String, isStoredInMemoryOnly: Bool)` on `ModelConfiguration`; `App`
    /// calls `T(…)`, `T.init(…)` and the implicit `.init(…)`. Returns the English output and Mode C's.
    static func twoModules(libraryInEnglish: Bool) throws -> (english: String, modeC: T0183Programs.Outcome) {
        let work = try W08R.temporaryDirectory("t0183")
        defer { try? FileManager.default.removeItem(at: work) }
        let fixture = T0183Programs.fixtures.appending(path: "limit-m5-two-modules")
        let products = try W08R.gikhExecutable().deletingLastPathComponent().path
        func library(_ sources: [String], into directory: String, _ extra: [String]) throws -> W08R.ProcessResult {
            let out = work.appending(path: directory)
            try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
            return try T0183Programs.swiftc(
                ["-parse-as-library", "-emit-module", "-emit-library", "-static", "-module-name", "Lib"] + sources + extra
                    + ["-emit-module-path", out.appending(path: "Lib.swiftmodule").path, "-o", out.appending(path: "libLib.a").path],
                in: work)
        }
        // English: Lib as a static library module, App against it.
        let englishLibrary = try library(try T0183Programs.files(fixture.appending(path: "english/Lib"), ".swift"), into: "en", [])
        #expect(englishLibrary.status == 0, "\(englishLibrary)")
        let en = work.appending(path: "en").path
        let englishApp = try T0183Programs.swiftc(
            try T0183Programs.files(fixture.appending(path: "english/App"), ".swift")
                + ["-I", en, "-L", en, "-lLib", "-o", work.appending(path: "english-app").path], in: work)
        #expect(englishApp.status == 0, "\(englishApp)")
        guard englishLibrary.status == 0, englishApp.status == 0 else { return ("", .refused("english", "")) }
        let english = T0183Programs.flat(try W08R.run(work.appending(path: "english-app"), [], in: work).standardOutput)
        // Mode C of App, against the English Lib or against Lib's Mode C.
        var libraryDirectory = en
        if !libraryInEnglish {
            let source = work.appending(path: "bLib")
            try FileManager.default.copyItem(at: fixture.appending(path: "gikh/Lib"), to: source)
            let converted = try T0183Programs.convert(source, to: work.appending(path: "cLib"), [], in: work)
            guard converted.status == 0 else { return (english, .refused("to-hybrid Lib", converted.standardError)) }
            let built = try library(try T0183Programs.files(work.appending(path: "cLib"), ".swift"), into: "c", ["-I", products])
            guard built.status == 0 else { return (english, .refused("swiftc Lib", built.standardError)) }
            libraryDirectory = work.appending(path: "c").path
        }
        let source = work.appending(path: "bApp")
        try FileManager.default.copyItem(at: fixture.appending(path: "gikh/App"), to: source)
        let converted = try T0183Programs.convert(source, to: work.appending(path: "cApp"), [], in: work)
        guard converted.status == 0 else { return (english, .refused("to-hybrid App", converted.standardError)) }
        let executable = work.appending(path: "app")
        let built = try T0183Programs.swiftc(
            ["-module-name", "App"] + (try T0183Programs.files(work.appending(path: "cApp"), ".swift"))
                + ["-I", products, "-L", products, "-lביבליאָטעק", "-I", libraryDirectory, "-L", libraryDirectory, "-lLib", "-o", executable.path],
            in: work)
        guard built.status == 0 else { return (english, .refused("swiftc App", built.standardError)) }
        return (english, .printed(T0183Programs.flat(try W08R.run(executable, [], in: work).standardOutput)))
    }

    /// m5 with the other module in ENGLISH: its initializer has no twin, so the implicit `.init("n",
    /// isStoredInMemoryOnly:)` (call 3), which keeps its Yiddish label, reaches a wrapper of the framework's
    /// and not the module's initializer. (As at c5959250; the limit of D-0133 point 6.)
    @Test func limit_anInitializerDeclaredByAnEnglishModule() throws {
        let (english, outcome) = try Self.twoModules(libraryInEnglish: true)
        #expect(english == "1 own 2 own 3 own done")
        withKnownIssue("documented limit of D-0139 point 4: m5 with an English module") {
            #expect(outcome == .printed(english))
        }
        #expect(outcome == .printed("1 own 2 own 3 done"), "the limit's outcome changed: \(outcome)")
    }

    /// m5 with the other module in Gikh: its Mode C carries the twin, and all three forms are right (the third
    /// was silent at c5959250). Not a limit: the counterpart of the test above.
    @Test func anInitializerDeclaredByAGikhModuleIsRight() throws {
        let (english, outcome) = try Self.twoModules(libraryInEnglish: false)
        #expect(english == "1 own 2 own 3 own done")
        #expect(outcome == .printed(english), "\(outcome)")
    }
}
