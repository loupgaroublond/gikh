// Task 0210, ruling 2 on the second review (evidence/W09/0206-review.md F2): `gikh to-hybrid` of a
// Mode A file prints the compound-collision lines `gikh to-yiddish` prints for it, at the same
// places, on the first run. On the reviewed tree it keeps the name English (the program is right)
// and says nothing: the collisions are a second list of the A→B result and the second caller
// prints only the first.
//
// The programs and the fixture lexicon are those of `T0206_1_CompoundNameCollisions` (the own name
// `overTake` would be written like the compound entry of `takeover`).
//
// Two controls kill surviving mutants of the review's table: m27 (`to-yiddish` prints only the
// first collision line of a file) and m24 (the collisions are not counted among the names that
// stay English).
//
// Measured on 4cdba7ab (evidence/W09/0210-red-run.log): the tests named `control_…` pass, every
// other test fails, the parameterized one in every argument.

import Foundation
import GikhCore
import Testing

@Suite struct T0210_2_CollisionLines {

    typealias Case = T0206_1_CompoundNameCollisions.Case
    static let cases = T0206_1_CompoundNameCollisions.cases

    /// One English file of a run.
    struct File: Sendable {
        var name: String
        var source: String
    }

    /// The review's program in three files: the entry's name and a local own name in one, a global
    /// own name in another, both used in the third. Four places of the own name.
    static let threeFiles: [File] = [
        File(
            name: "one.swift",
            source: """
                let takeover = 2
                func show() -> Int {
                    let overTake = 1
                    return overTake
                }

                """),
        File(name: "two.swift", source: "let overTake = 7\n"),
        File(name: "main.swift", source: "print(takeover, show(), overTake)\n"),
    ]

    struct Runs {
        var toYiddish: W08R.ProcessResult
        var toHybrid: W08R.ProcessResult
        /// The `.swift` files `to-hybrid` wrote, by name.
        var hybrid: [String: [UInt8]]
    }

    /// `gikh to-yiddish a -o b` and `gikh to-hybrid a -o c` of the same English files with the
    /// fixture lexicon, each on its first run (with `project`, each with a project directory of
    /// its own that holds no dictionary yet).
    static func run(_ files: [File], vocabulary: T0206_1_CompoundNameCollisions.Vocabulary, project: Bool) throws -> Runs {
        let work = try T0210.work("lines")
        defer { try? FileManager.default.removeItem(at: work) }
        try T0189.writeLexicon(in: work, suggested: try T0206_1_CompoundNameCollisions.vocabulary(vocabulary).suggested)
        for file in files { try T0189.write(file.source, work.appending(path: "a/\(file.name)")) }
        for directory in ["p", "q"] {
            try FileManager.default.createDirectory(at: work.appending(path: directory), withIntermediateDirectories: true)
        }
        func options(_ directory: String) -> [String] {
            ["--lexicon", "lex"] + (project ? ["--project", directory, "--module", "Main"] : [])
        }
        let toYiddish = try W08R.gikh(["to-yiddish", "a", "-o", "b"] + options("p"), in: work)
        let toHybrid = try W08R.gikh(["to-hybrid", "a", "-o", "c"] + options("q"), in: work)
        var hybrid: [String: [UInt8]] = [:]
        for file in files {
            if let bytes = try? T0189.bytes(work.appending(path: "c/\(file.name)")) { hybrid[file.name] = bytes }
        }
        return Runs(toYiddish: toYiddish, toHybrid: toHybrid, hybrid: hybrid)
    }

    /// The lines of `output` that start with `a/<file>:<line>:<column>:` at `place` and hold `name`.
    static func lines(_ output: String, file: String, at place: T0206.Place, holding name: String) -> [String] {
        T0189.lines(output, at: "a/\(file)", line: place.line, column: place.column).filter { T0189.contains($0, name) }
    }

    /// The lines of `output` that start with `a/<file>:` and hold `"<name>"` (the name in double
    /// quotes, as every message of `gikh` writes a name).
    static func lines(_ output: String, file: String, quoting name: String) -> [String] {
        T0210.lines(output, startingWith: "a/\(file)").filter { T0189.contains($0, "\"\(name)\"") }
    }

    /// `to-hybrid` says, for each file, what `to-yiddish` says about the own name: a line at every
    /// place where `to-yiddish` has one (and it has one somewhere), and as many lines in all.
    static func expectTheSameLines(
        _ files: [File], own: String, _ got: Runs, _ context: String, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        let yiddish = got.toYiddish.standardError + got.toYiddish.standardOutput
        let hybrid = got.toHybrid.standardError + got.toHybrid.standardOutput
        var places = 0
        for file in files {
            for place in T0206.places(of: own, in: file.source) where !lines(yiddish, file: file.name, at: place, holding: own).isEmpty {
                places += 1
                #expect(
                    !lines(hybrid, file: file.name, at: place, holding: own).isEmpty,
                    "\(context): to-hybrid has no line at a/\(file.name):\(place.line):\(place.column) that names \(own): \(got.toHybrid)",
                    sourceLocation: sourceLocation)
            }
            let (said, wanted) = (lines(hybrid, file: file.name, quoting: own).count, lines(yiddish, file: file.name, quoting: own).count)
            #expect(
                said == wanted, "\(context): to-hybrid has \(said) lines about \(own) in \(file.name), to-yiddish \(wanted)",
                sourceLocation: sourceLocation)
        }
        #expect(places > 0, "\(context): to-yiddish says no collision: \(got.toYiddish)", sourceLocation: sourceLocation)
        // The conversion itself is as before: every file is written.
        #expect(got.toHybrid.status == 0, "\(context): to-hybrid: \(got.toHybrid)", sourceLocation: sourceLocation)
        #expect(got.hybrid.count == files.count, "\(context): to-hybrid wrote \(got.hybrid.keys.sorted())", sourceLocation: sourceLocation)
    }

    // MARK: to-hybrid says it

    @Test(arguments: cases)
    func toHybridOfAnEnglishFileSaysTheCollisionsThatToYiddishSays(c: Case) throws {
        for project in c.localOnly ? [true, false] : [true] {
            let files = [File(name: "main.swift", source: c.source)]
            let got = try Self.run(files, vocabulary: c.vocabulary, project: project)
            Self.expectTheSameLines(files, own: c.own, got, "\(c.name), project \(project)")
        }
    }

    @Test func toHybridOfThreeEnglishFilesSaysTheCollisionsOfEach() throws {
        let got = try Self.run(Self.threeFiles, vocabulary: .two, project: true)
        Self.expectTheSameLines(Self.threeFiles, own: "overTake", got, "three files")
    }

    // MARK: Controls (pass on 4cdba7ab)

    /// `to-yiddish` says a collision once for each place of the name: exactly one line at every
    /// place the own name stands in the English file, and no further line about it in that file.
    /// Kills m27.
    @Test(arguments: cases)
    func control_toYiddishSaysACollisionOnceForEachPlace(c: Case) throws {
        for project in c.localOnly ? [true, false] : [true] {
            let files = [File(name: "main.swift", source: c.source)]
            let got = try Self.run(files, vocabulary: c.vocabulary, project: project)
            Self.expectOneLineForEachPlace(files, own: c.own, got.toYiddish, "\(c.name), project \(project)")
        }
    }

    @Test func control_toYiddishSaysACollisionOnceForEachPlaceOfThreeFiles() throws {
        let got = try Self.run(Self.threeFiles, vocabulary: .two, project: true)
        Self.expectOneLineForEachPlace(Self.threeFiles, own: "overTake", got.toYiddish, "three files")
    }

    static func expectOneLineForEachPlace(
        _ files: [File], own: String, _ result: W08R.ProcessResult, _ context: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        #expect(result.status == 0, "\(context): \(result)", sourceLocation: sourceLocation)
        for file in files {
            let places = T0206.places(of: own, in: file.source)
            for place in places {
                #expect(
                    lines(result.standardError, file: file.name, at: place, holding: own).count == 1,
                    "\(context): not one line at a/\(file.name):\(place.line):\(place.column): \(result)", sourceLocation: sourceLocation)
            }
            #expect(
                lines(result.standardError, file: file.name, quoting: own).count == places.count,
                "\(context): \(places.count) places of \(own) in \(file.name), but the lines are: \(result)", sourceLocation: sourceLocation)
        }
    }

    /// The count of the last line of `to-yiddish` (`to-yiddish: <f> files, <k> names stay English;
    /// …`, docs/a-to-b.md §8): the second number of the last line that starts with `to-yiddish:`.
    static func namesThatStayEnglish(_ result: W08R.ProcessResult) throws -> Int {
        let summary = try #require(T0210.lines(result.standardError).last { $0.hasPrefix("to-yiddish:") }, "no summary line: \(result)")
        let numbers = summary.split(whereSeparator: { !("0"..."9").contains($0) }).compactMap { Int($0) }
        try #require(numbers.count >= 2, "the summary line has no two numbers: \(summary)")
        return numbers[1]
    }

    /// Every place of a name that stays English because of a compound entry is counted among the
    /// names that stay English: the count of the run is the count of the same program with a
    /// harmless name, plus the places of the own name. Kills m24.
    @Test(arguments: cases)
    func control_theCollisionsAreCountedAmongTheNamesThatStayEnglish(c: Case) throws {
        let harmless = T0206.replacing(c.own, with: c.harmless, in: c.source)
        let with = try Self.run([File(name: "main.swift", source: c.source)], vocabulary: c.vocabulary, project: true)
        let without = try Self.run([File(name: "main.swift", source: harmless)], vocabulary: c.vocabulary, project: true)
        let places = T0206.places(of: c.own, in: c.source).count
        try #require(places >= 2)
        #expect(
            try Self.namesThatStayEnglish(with.toYiddish) == (try Self.namesThatStayEnglish(without.toYiddish)) + places,
            "\(c.name): \(places) places of \(c.own): \(with.toYiddish)\nwith a harmless name: \(without.toYiddish)")
    }

    /// With a harmless name of the same shape neither command says anything about it, and
    /// `to-hybrid` writes its file: the lines asked for above are about the collision alone.
    @Test(arguments: cases)
    func control_withAHarmlessNameNeitherCommandSaysAnything(c: Case) throws {
        let source = T0206.replacing(c.own, with: c.harmless, in: c.source)
        let got = try Self.run([File(name: "main.swift", source: source)], vocabulary: c.vocabulary, project: true)
        #expect(got.toYiddish.status == 0, "\(c.name): \(got.toYiddish)")
        #expect(got.toHybrid.status == 0, "\(c.name): \(got.toHybrid)")
        #expect(got.hybrid.count == 1, "\(c.name): to-hybrid wrote \(got.hybrid.keys.sorted())")
        for result in [got.toYiddish, got.toHybrid] {
            #expect(T0206.lines(result.standardError + result.standardOutput, holding: c.harmless).isEmpty, "\(c.name): \(result)")
        }
    }
}
