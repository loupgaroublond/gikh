// Task 0163, finding F1: what a program MEANS after `gikh to-hybrid` when it declares an initializer on a
// library type that has a variadic initializer entry (rule B of task 0140). Tests/Fixtures/T0163/meaning/<case>:
// `english/` is a runnable program whose own initializer prints `own`; `gikh/` is `gikh to-yiddish` of it.
// Each case is converted by the `gikh` of this build with the compiled dictionaries, compiled as `gikh compile`
// compiles, and run. The fixed direction: Mode C prints what the English prints, or the conversion or the
// compilation fails. Never a program that builds and prints something else.
//
// At fc71840f: `same-file` and `other-file` (with the computed facts and with `--no-target-facts`) build and
// print `1 done` where the English prints `1 own done`. The other cases print what the English prints and must
// keep doing so; `protocol-extension` and `defaulted-parameter` are the two where a fix that merely leaves the
// call's labels Yiddish whenever the program has an initializer with those labels turns a right program wrong
// (measured: evidence/W08/0163-tests-report.md §2).

import Foundation
import Testing

@Suite struct T0163_2_OwnInitializerMeaning {

    static let fixtures: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/T0163/meaning")
        .standardizedFileURL

    enum Outcome: Equatable, CustomStringConvertible {
        case printed(String)
        case refused(String)
        var description: String {
            switch self {
            case .printed(let text): return "printed \(text.debugDescription)"
            case .refused(let step): return "refused at \(step)"
            }
        }
    }

    static func swiftc(_ arguments: [String], in directory: URL) throws -> W08R.ProcessResult {
        try W08R.run(URL(filePath: "/usr/bin/xcrun"), ["swiftc", "-swift-version", "6"] + arguments, in: directory)
    }

    static func files(_ directory: URL, _ suffix: String) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: directory.path).filter { $0.hasSuffix(suffix) }.sorted()
            .map { directory.appending(path: $0).path }
    }

    static func english(_ name: String, in work: URL) throws -> String {
        let executable = work.appending(path: "english-program")
        let built = try swiftc(try files(fixtures.appending(path: "\(name)/english"), ".swift") + ["-o", executable.path], in: work)
        #expect(built.status == 0, "the English program of \(name) does not compile: \(built)")
        guard built.status == 0 else { return "" }
        return try W08R.run(executable, [], in: work).standardOutput
    }

    /// Mode B → Mode C → a program → its output; `.refused` when `to-hybrid` or the compiler says no.
    static func modeC(_ name: String, _ extra: [String], in work: URL, tag: String) throws -> Outcome {
        let gikh = try W08R.gikhExecutable()
        let source = work.appending(path: "b-\(tag)")
        try FileManager.default.copyItem(at: fixtures.appending(path: "\(name)/gikh"), to: source)
        let output = work.appending(path: "c-\(tag)")
        let converted = try W08R.run(gikh, ["to-hybrid", source.path, "-o", output.path] + extra, in: work)
        guard converted.status == 0 else { return .refused("to-hybrid") }
        let implicit = try W08R.run(gikh, ["implicit-imports", output.appending(path: "_GikhImplicitImports.swift").path], in: work)
        #expect(implicit.status == 0, "\(implicit)")
        let products = gikh.deletingLastPathComponent().path
        let executable = work.appending(path: "program-\(tag)")
        let built = try swiftc(
            try files(output, ".swift") + ["-I", products, "-L", products, "-lביבליאָטעק", "-o", executable.path], in: work)
        guard built.status == 0 else { return .refused("swiftc") }
        return .printed(try W08R.run(executable, [], in: work).standardOutput)
    }

    /// The English output, and that Mode C is not a program that prints something else.
    static func expectNeverSilentlyDifferent(
        _ name: String, _ extra: [String] = [], english expected: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> Outcome {
        let work = try W08R.temporaryDirectory("t0163")
        defer { try? FileManager.default.removeItem(at: work) }
        let english = try Self.english(name, in: work)
        #expect(english == expected, "the English program of \(name)", sourceLocation: sourceLocation)
        let outcome = try modeC(name, extra, in: work, tag: "x")
        if case .printed(let text) = outcome {
            #expect(text == english, "\(name): Mode C builds and prints \(text.debugDescription), the English \(english.debugDescription)", sourceLocation: sourceLocation)
        }
        return outcome
    }

    // MARK: Fail at the head

    @Test func anOwnInitializerInTheSameFile() throws {
        _ = try Self.expectNeverSilentlyDifferent("same-file", english: "1\nown\ndone\n")
    }

    @Test func anOwnInitializerInAnotherFileOfTheTarget() throws {
        _ = try Self.expectNeverSilentlyDifferent("other-file", english: "1\nown\ndone\n")
    }

    /// Choice-dependent (report §3): holds when the rule is local to the file that declares the initializer
    /// (choice 1). Under a rule that needs the target's facts this is D-0116's opt-out and the test is dropped.
    @Test func anOwnInitializerInAnotherFileWithoutTheFacts() throws {
        _ = try Self.expectNeverSilentlyDifferent("other-file", ["--no-target-facts"], english: "1\nown\ndone\n")
    }

    // MARK: Pass at the head and must keep passing

    @Test func withoutAnOwnInitializerTheFallbackStillFires() throws {
        // D-0115: the call is written with the English label and reaches the framework's initializer.
        let outcome = try Self.expectNeverSilentlyDifferent("control", english: "1\ndone\n")
        #expect(outcome == .printed("1\ndone\n"), "\(outcome)")
    }

    @Test func anOwnInitializerWithAnotherLabelAndTheFrameworksCallBesideIt() throws {
        let outcome = try Self.expectNeverSilentlyDifferent("other-label", english: "1\nown\n2\ndone\n")
        #expect(outcome == .printed("1\nown\n2\ndone\n"), "\(outcome)")
    }

    @Test func anInitializerInAProtocolExtensionDoesNotTakeTheFrameworksCall() throws {
        let outcome = try Self.expectNeverSilentlyDifferent("protocol-extension", english: "1\ndone\n")
        #expect(outcome == .printed("1\ndone\n"), "\(outcome)")
    }

    @Test func anOwnInitializerWithOneMoreDefaultedParameterDoesNotTakeTheFrameworksCall() throws {
        let outcome = try Self.expectNeverSilentlyDifferent("defaulted-parameter", english: "1\ndone\n")
        #expect(outcome == .printed("1\ndone\n"), "\(outcome)")
    }

    /// The class and task of a label rule B rewrites, in the fallback report (mutation M14 of the review
    /// survived the suite: `T0104.fallbackRows` does not compare the class).
    @Test func aRewrittenInitializerLabelIsReportedInClassVariadic() throws {
        let work = try W08R.temporaryDirectory("t0163")
        defer { try? FileManager.default.removeItem(at: work) }
        let gikh = try W08R.gikhExecutable()
        let source = work.appending(path: "b")
        try FileManager.default.copyItem(at: Self.fixtures.appending(path: "control/gikh"), to: source)
        let report = work.appending(path: "report.tsv")
        let converted = try W08R.run(
            gikh, ["to-hybrid", source.path, "-o", work.appending(path: "c").path, "--fallback-report", report.path], in: work)
        #expect(converted.status == 0, "\(converted)")
        let rows = String(decoding: try Data(contentsOf: report), as: UTF8.self).split(separator: "\n")
            .map { $0.split(separator: "\t", omittingEmptySubsequences: false).map(String.init) }
            .filter { $0.count >= 6 && $0[5] == "isStoredInMemoryOnly" }
        #expect(rows.count == 1, "\(rows)")
        for row in rows {
            #expect(row[3] == "variadic" && row[4] == "0095", "\(row)")
        }
    }
}
