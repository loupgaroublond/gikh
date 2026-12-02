// Task 0145, D-0116, the suspicion of review 25 (evidence/W00/review-25-d0113.md §2) made
// concrete: a program whose conversion WITHOUT the target facts compiles, without a warning, and
// means something else. Tests/Fixtures/T0145/meaning: the English program prints `2 2 own`; its
// Yiddish source (gikh/, `gikh to-yiddish` of english/) converted file by file with empty facts
// prints `1 1 n` at 5a676ba3: the conformer's גוף becomes `body` while the own protocol's
// requirement in the other file stays גוף, so the default implementation wins, and the own
// `subscript(שליסל־וועג:)` call becomes the builtin `[keyPath:]`.
//
// The default `gikh to-hybrid <dir>` must give the English program's output. The Mode C is
// compiled as `gikh compile` compiles (the implicit imports file, ביבליאָטעק from the products
// directory beside `gikh`).

import Foundation
import Testing

@Suite struct T0145_2_Meaning {

    static func build(_ sources: [URL], extra: [String], to executable: URL, in work: T0145.Work) throws -> W08R.ProcessResult {
        try W08R.run(
            URL(filePath: "/usr/bin/xcrun"),
            ["swiftc", "-swift-version", "6"] + sources.map(\.path) + extra + ["-o", executable.path], in: work.root)
    }

    static func modeCOutput(_ arguments: [String], in work: T0145.Work, name: String) throws -> String {
        try T0145.gikh(["to-hybrid", "f/meaning/gikh", "-o", name] + arguments, in: work)
        let directory = work.root.appending(path: name)
        try T0145.gikh(["implicit-imports", "\(name)/_GikhImplicitImports.swift"], in: work)
        let products = try W08R.gikhExecutable().deletingLastPathComponent().path
        let sources = ["Model.swift", "main.swift", "_GikhImplicitImports.swift"].map { directory.appending(path: $0) }
        let executable = work.root.appending(path: "\(name)-program")
        let built = try build(sources, extra: ["-I", products, "-L", products, "-lביבליאָטעק"], to: executable, in: work)
        #expect(built.status == 0, "swiftc on \(name): \(built)")
        #expect(!built.standardError.contains("warning:"), "swiftc on \(name) warns: \(built)")
        guard built.status == 0 else { return "" }
        let ran = try W08R.run(executable, [], in: work.root)
        #expect(ran.status == 0)
        return ran.standardOutput
    }

    @Test func theEnglishProgramPrintsWhatIsExpected() throws {
        let work = try T0145.work()
        defer { work.remove() }
        let english = work.fixtures.appending(path: "meaning/english")
        let executable = work.root.appending(path: "english-program")
        let built = try Self.build(
            [english.appending(path: "Model.swift"), english.appending(path: "main.swift")], extra: [], to: executable, in: work)
        #expect(built.status == 0, "\(built)")
        let ran = try W08R.run(executable, [], in: work.root)
        #expect(ran.standardOutput == "2\n2\nown\n")
        #expect(ran.standardOutput == String(decoding: try Data(contentsOf: work.fixtures.appending(path: "meaning/expected.txt")), as: UTF8.self))
    }

    @Test func aDirectoryConvertedByDefaultMeansWhatTheEnglishMeans() throws {
        let work = try T0145.work()
        defer { work.remove() }
        #expect(try Self.modeCOutput([], in: work, name: "default") == "2\n2\nown\n")
    }

    @Test func withoutTheFactsTheSameSourceCompilesAndMeansSomethingElse() throws {
        // Why the default matters, kept as a record: this is the silent change the opt-out allows
        // when the files given are one target after all.
        let work = try T0145.work()
        defer { work.remove() }
        #expect(try Self.modeCOutput([T0145.optOut], in: work, name: "off") == "1\n1\nn\n")
    }
}
