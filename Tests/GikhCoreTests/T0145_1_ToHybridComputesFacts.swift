// Task 0145, D-0116: `gikh to-hybrid` without `--target-facts` computes the target facts from the
// `.gikh` files it was given (a directory is one target) and uses them, so that what it writes is
// what `gikh target-facts <inputs> -o F` followed by `gikh to-hybrid <inputs> --target-facts F`
// writes, byte for byte; `--no-target-facts` turns that off (today's output: empty facts); with
// `--target-facts` the file given is used and nothing is computed.
//
// The target (Tests/Fixtures/T0145/target): Model.gikh declares the program's own protocol
// ״פֿאָרעם with the requirement גוף (`body`, a requirement of the framework's protocol of that
// name), an own `subscript(שליסל־וועג:)` (`keyPath`) and a struct with the properties עלעמענט and
// פֿאַררוקונג (`element`, `offset`); main.gikh and Sub/Extra.gikh use them. Without the facts of
// the other files each use gets its English fallback.

import Foundation
import Testing

@Suite struct T0145_1_ToHybridComputesFacts {

    static let subscriptUse = "[שליסל־וועג: "

    @Test func aDirectoryIsConvertedWithTheFactsOfItsFiles() throws {
        let work = try T0145.work()
        defer { work.remove() }
        try T0145.gikh(["to-hybrid", "f/target", "-o", "default"], in: work)
        try T0145.twoSteps(["f/target"], into: "steps", in: work)
        try T0145.expectSameFiles(work.root.appending(path: "default"), work.root.appending(path: "steps"), count: 6, "to-hybrid <dir>")
        // That the comparison is about something: the cross-file names stay Yiddish.
        let main = try T0145.code(work.root.appending(path: "default/main.swift"))
        #expect(T0145.has(main, "    var גוף: "))
        #expect(T0145.has(main, Self.subscriptUse))
        #expect(T0145.has(main, "print(p.עלעמענט + p.פֿאַררוקונג)"))
        let extra = try T0145.code(work.root.appending(path: "default/Sub/Extra.swift"))
        #expect(T0145.has(extra, "איקס.עלעמענט + איקס.פֿאַררוקונג"))
        #expect(T0145.has(extra, "    var גוף: "))
    }

    @Test func theOptOutGivesTheConversionWithEmptyFacts() throws {
        let work = try T0145.work()
        defer { work.remove() }
        // The option takes no value and may stand before or after the paths.
        try T0145.gikh(["to-hybrid", "f/target", T0145.optOut, "-o", "off"], in: work)
        try T0145.gikh(["to-hybrid", T0145.optOut, "f/target", "-o", "off2"], in: work)
        try T0145.gikh(["to-hybrid", "f/target", "-o", "empty", "--target-facts", "f/empty-facts.txt"], in: work)
        try T0145.expectSameFiles(work.root.appending(path: "off"), work.root.appending(path: "empty"), count: 6, "the option after the path")
        try T0145.expectSameFiles(work.root.appending(path: "off2"), work.root.appending(path: "empty"), count: 6, "the option first")
        let main = try T0145.code(work.root.appending(path: "off/main.swift"))
        #expect(T0145.has(main, "    var body: "))
        #expect(T0145.has(main, "[keyPath: "))
        #expect(T0145.has(main, "print(p.element + p.offset)"))
    }

    @Test func aFactsFileGivenIsUsedAndNothingIsComputed() throws {
        // other-facts.txt holds only the own subscript: neither the computed facts nor none.
        let work = try T0145.work()
        defer { work.remove() }
        try T0145.gikh(["to-hybrid", "f/target", "-o", "given", "--target-facts", "f/other-facts.txt"], in: work)
        let main = try T0145.code(work.root.appending(path: "given/main.swift"))
        #expect(T0145.has(main, Self.subscriptUse))
        #expect(T0145.has(main, "    var body: "))
        #expect(T0145.has(main, "print(p.element + p.offset)"))
        let extra = try T0145.code(work.root.appending(path: "given/Sub/Extra.swift"))
        #expect(T0145.has(extra, "איקס.element + איקס.offset"))
    }

    @Test func theFactsFileAndTheOptOutTogetherAreAUsageError() throws {
        let work = try T0145.work()
        defer { work.remove() }
        try T0145.gikh(
            ["to-hybrid", "f/target", "-o", "both", "--target-facts", "f/other-facts.txt", T0145.optOut], in: work, expecting: 64)
        #expect(try T0145.files(work.root.appending(path: "both")).isEmpty)
    }

    @Test func severalFileArgumentsAreOneTarget() throws {
        let work = try T0145.work()
        defer { work.remove() }
        let inputs = ["f/target/main.gikh", "f/target/Sub/Extra.gikh", "f/target/Model.gikh"]
        try T0145.gikh(["to-hybrid"] + inputs + ["-o", "default"], in: work)
        try T0145.twoSteps(inputs, into: "steps", in: work)
        try T0145.expectSameFiles(work.root.appending(path: "default"), work.root.appending(path: "steps"), count: 6, "to-hybrid <file>...")
        #expect(T0145.has(try T0145.code(work.root.appending(path: "default/main.swift")), "print(p.עלעמענט + p.פֿאַררוקונג)"))
        #expect(T0145.has(try T0145.code(work.root.appending(path: "default/Extra.swift")), "איקס.עלעמענט + איקס.פֿאַררוקונג"))
    }

    @Test func theFactsAreThoseOfTheFilesGivenOnly() throws {
        // Two of the three files: Model.gikh is not given, so its declarations are not the target's.
        let work = try T0145.work()
        defer { work.remove() }
        let inputs = ["f/target/main.gikh", "f/target/Sub/Extra.gikh"]
        try T0145.gikh(["to-hybrid"] + inputs + ["-o", "default"], in: work)
        try T0145.twoSteps(inputs, into: "steps", in: work)
        try T0145.expectSameFiles(work.root.appending(path: "default"), work.root.appending(path: "steps"), count: 4, "two of three files")
        let main = try T0145.code(work.root.appending(path: "default/main.swift"))
        #expect(T0145.has(main, "[keyPath: "))
        #expect(T0145.has(main, "print(p.element + p.offset)"))
    }

    @Test func aSingleFileIsConvertedWithItsOwnFacts() throws {
        let work = try T0145.work()
        defer { work.remove() }
        for file in ["main", "Model"] {
            let input = "f/target/\(file).gikh"
            try T0145.gikh(["to-hybrid", input, "-o", "default-\(file)"], in: work)
            try T0145.twoSteps([input], into: "steps-\(file)", in: work)
            try T0145.expectSameFiles(
                work.root.appending(path: "default-\(file)"), work.root.appending(path: "steps-\(file)"), count: 2, "to-hybrid \(file).gikh")
        }
        // The form that writes one file's Mode C to standard output (docs/tooling.md §6): the same
        // text without the `#sourceLocation` line.
        let printed = try T0145.gikh(["to-hybrid", "f/target/main.gikh"], in: work)
        let written = try T0145.code(work.root.appending(path: "steps-main/main.swift")).joined(separator: "\n")
        #expect(Array(printed.standardOutput.utf8) == Array(written.utf8))
        #expect(T0145.has(try T0145.code(work.root.appending(path: "default-main/main.swift")), "[keyPath: "))
    }

    @Test func theFallbackReportIsThatOfTheConversionWithFacts() throws {
        let work = try T0145.work()
        defer { work.remove() }
        try T0145.gikh(["to-hybrid", "f/target", "-o", "default", "--fallback-report", "default.tsv"], in: work)
        try T0145.twoSteps(["f/target"], into: "steps", in: work, extra: ["--fallback-report", "steps.tsv"])
        let got = try Data(contentsOf: work.root.appending(path: "default.tsv"))
        let expected = try Data(contentsOf: work.root.appending(path: "steps.tsv"))
        #expect(got == expected)
        let rows = String(decoding: got, as: UTF8.self).split(separator: "\n").map(String.init)
        for english in ["body", "keyPath", "element", "offset"] {
            #expect(!T0145.has(rows, "\t\(english)\t"), "a row for \(english)")
        }
        // And with the opt-out the rows are there.
        try T0145.gikh(["to-hybrid", "f/target", "-o", "off", T0145.optOut, "--fallback-report", "off.tsv"], in: work)
        let off = String(decoding: try Data(contentsOf: work.root.appending(path: "off.tsv")), as: UTF8.self)
            .split(separator: "\n").map(String.init)
        for english in ["body", "keyPath", "element", "offset"] {
            #expect(T0145.has(off, "\t\(english)\t"), "no row for \(english) with \(T0145.optOut)")
        }
    }

    @Test func theSourceMapIsThatOfTheConversionWithFacts() throws {
        let work = try T0145.work()
        defer { work.remove() }
        try T0145.gikh(["to-hybrid", "f/target", "-o", "default"], in: work)
        let map = String(decoding: try Data(contentsOf: work.root.appending(path: "default/main.gikhmap")), as: UTF8.self)
            .split(separator: "\n").map(String.init)
        // `print` stays a fallback with or without facts (variadic); the four cross-file names do not.
        for english in ["body", "keyPath", "element", "offset"] {
            #expect(!T0145.has(map, "\tfallback\t\(english)\t"), "a fallback row for \(english) with the target's facts")
        }
        #expect(T0145.has(map, "\tname\tגוף\tגוף"))
        #expect(T0145.has(map, "\tname\tשליסל־וועג\tשליסל־וועג"))
        // C→B of the Mode C written gives the source back.
        try T0145.gikh(["to-yiddish", "default/main.swift", "-o", "back"], in: work)
        let back = try Data(contentsOf: work.root.appending(path: "back/main.gikh"))
        #expect(back == (try Data(contentsOf: work.target.appending(path: "main.gikh"))))
    }

    @Test func anInputThatCannotBeReadAsModeBStillFailsTheRun() throws {
        let work = try T0145.work()
        defer { work.remove() }
        try W08R.write("דרוקן(\"אָן אַ סוף)\n", to: work.target.appending(path: "bad.gikh"))
        let result = try T0145.gikh(["to-hybrid", "f/target", "-o", "out"], in: work, expecting: 1)
        #expect(T0145.has(result.standardError.split(separator: "\n").map(String.init), "bad.gikh:1:"))
    }
}
