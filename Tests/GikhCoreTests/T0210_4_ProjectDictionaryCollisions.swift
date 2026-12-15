// Task 0210, ruling 4 on the second review (evidence/W09/0206-review.md F4): a project dictionary
// that maps two different English names to one Yiddish name is an error. `gikh to-yiddish
// --project` refuses it (non-zero exit, both entries named, nothing written), also when the entry
// was made by hand and collides with a compound entry of the lexicon; `gikh to-hybrid` given such
// a dictionary refuses too.
//
// On the reviewed tree an entry `overTake` written like the compound entry of `takeover` gets a
// warning and exit 0, both names are written as the compound, the Mode B program prints `1 1` for
// `2 1`, and `to-english` gives back `overTake` for both.
//
// The fixture lexicon is that of `T0206_1_CompoundNameCollisions` (`takeover` is the compound of
// the words of `over` and `take`).
//
// Measured on 4cdba7ab (evidence/W09/0210-red-run.log): the tests named `control_…` pass, every
// other test fails, the parameterized one in every argument.

import Foundation
import GikhCore
import Testing

@Suite struct T0210_4_ProjectDictionaryCollisions {

    typealias Words = T0206_1_CompoundNameCollisions

    static let compound = Words.j(Words.over, Words.take)

    /// One hand-made entry that is written like the compound entry of `takeover`, and an English
    /// program that uses both names.
    struct Collision: Sendable, CustomTestStringConvertible {
        var name: String
        var namespace: String
        var english: String
        var yiddish: String
        /// The English name the entry's Yiddish reads back as.
        var other: String
        var source: String
        var testDescription: String { name }
    }

    static let reviewProgram = """
        let takeover = 2
        func show() {
            let overTake = 1
            print(takeover, overTake)
        }
        show()

        """

    static let collisions: [Collision] = [
        // The review's entry and program.
        Collision(
            name: "a name of the module", namespace: "Main", english: "overTake", yiddish: compound, other: "takeover",
            source: reviewProgram),
        Collision(
            name: "a member", namespace: "Main.Box", english: "overTake", yiddish: compound, other: "takeover",
            source: """
                struct Box {
                    var takeover = 2
                    var overTake = 1
                }
                let box = Box()
                print(box.takeover, box.overTake)

                """),
        Collision(
            name: "a type name", namespace: "Main", english: "OverTake", yiddish: T0189.gershayim + compound, other: "Takeover",
            source: """
                struct Takeover { var count = 2 }
                struct OverTake { var count = 1 }
                print(Takeover().count, OverTake().count)

                """),
        Collision(
            name: "another English word altogether", namespace: "Main", english: "last", yiddish: compound, other: "takeover",
            source: """
                let takeover = 2
                let last = 1
                print(takeover, last)

                """),
        // The dictionary is wrong whatever the program holds.
        Collision(
            name: "a program that uses neither name", namespace: "Main", english: "overTake", yiddish: compound, other: "takeover",
            source: "print(1)\n"),
    ]

    enum Command: String, Sendable, CaseIterable, CustomTestStringConvertible {
        /// `gikh to-yiddish a -o out --project p`.
        case toYiddish = "to-yiddish"
        /// `gikh to-hybrid a -o out --project p`, the English file.
        case toHybridOfEnglish = "to-hybrid of the English file"
        /// `gikh to-hybrid b -o out --project p`, the Mode B file (made without the dictionary).
        case toHybridOfYiddish = "to-hybrid of the Mode B file"
        var testDescription: String { rawValue }
    }

    struct Outcome {
        var result: W08R.ProcessResult
        /// The files under the output directory, by relative path.
        var written: [String]
        var dictionaryBefore: [UInt8]
        var dictionaryAfter: [UInt8]?
        /// The Mode B file of the run made without the dictionary (the input of
        /// `.toHybridOfYiddish`).
        var modeBWithoutTheDictionary: W08R.ProcessResult
    }

    /// Writes the fixture lexicon, the English file `a/main.swift` and the project dictionary
    /// `p/לעקסיקאן.yaml` with `entries` (one per line, from line 3), and runs `command`.
    static func run(
        _ command: Command, source: String, entries: [(namespace: String, english: String, yiddish: String)]
    ) throws -> Outcome {
        let work = try T0210.work("dictionary")
        defer { try? FileManager.default.removeItem(at: work) }
        try T0189.writeLexicon(in: work, suggested: try Words.vocabulary(.two).suggested)
        try T0189.write(source, work.appending(path: "a/main.swift"))
        try FileManager.default.createDirectory(at: work.appending(path: "empty"), withIntermediateDirectories: true)
        // Mode B without the dictionary: the first run, with a project directory that holds none.
        let plain = try W08R.gikh(["to-yiddish", "a", "-o", "b", "--lexicon", "lex", "--project", "empty", "--module", "Main"], in: work)
        let dictionary = try T0210.writeProjectDictionary(entries, in: work.appending(path: "p"))
        let before = try T0189.bytes(dictionary)
        let options = ["-o", "out", "--lexicon", "lex", "--project", "p", "--module", "Main"]
        let result: W08R.ProcessResult
        switch command {
        case .toYiddish: result = try W08R.gikh(["to-yiddish", "a"] + options, in: work)
        case .toHybridOfEnglish: result = try W08R.gikh(["to-hybrid", "a"] + options, in: work)
        case .toHybridOfYiddish: result = try W08R.gikh(["to-hybrid", "b"] + options, in: work)
        }
        return Outcome(
            result: result, written: try T0210.snapshot(work.appending(path: "out")).keys.sorted(), dictionaryBefore: before,
            dictionaryAfter: try? T0189.bytes(dictionary), modeBWithoutTheDictionary: plain)
    }

    /// The command refused the dictionary: non-zero, nothing written, the dictionary untouched,
    /// and the output names the dictionary's file with the line of each of `lines`, and a line that
    /// names the dictionary's file holds each of `names` (capitals not compared: a type's name may
    /// be said as its word).
    static func expectRefused(
        _ got: Outcome, lines: [Int], names: [String], _ context: String, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        #expect(got.result.status != 0, "\(context): \(got.result)", sourceLocation: sourceLocation)
        #expect(got.written.isEmpty, "\(context): written: \(got.written)", sourceLocation: sourceLocation)
        #expect(got.dictionaryAfter == got.dictionaryBefore, "\(context): the dictionary was changed", sourceLocation: sourceLocation)
        let output = got.result.standardError + got.result.standardOutput
        for line in lines {
            #expect(
                T0189.names(output, file: ProjectDictionary.fileName, line: line),
                "\(context): line \(line) of the dictionary is not named: \(got.result)", sourceLocation: sourceLocation)
        }
        for name in names {
            #expect(
                T0210.lines(output).contains { T0189.contains($0, ProjectDictionary.fileName) && T0189.contains($0.lowercased(), name.lowercased()) },
                "\(context): no line about the dictionary names \(name): \(got.result)", sourceLocation: sourceLocation)
        }
    }

    // MARK: An entry written like a compound entry of the lexicon

    @Test(arguments: collisions, Command.allCases)
    func aHandMadeEntryWrittenLikeACompoundEntryIsRefused(c: Collision, command: Command) throws {
        let got = try Self.run(command, source: c.source, entries: [(c.namespace, c.english, c.yiddish)])
        try #require(got.modeBWithoutTheDictionary.status == 0, "\(c.name): to-yiddish without the dictionary: \(got.modeBWithoutTheDictionary)")
        // Both are named: the entry by its line, the lexicon's entry by its English name.
        Self.expectRefused(got, lines: [3], names: [c.other], "\(c.name), \(command)")
    }

    // MARK: Controls (pass on 4cdba7ab)

    /// Two entries of one namespace with one Yiddish name are refused already (the strict map of
    /// W02.6): non-zero, nothing written, and both entries are named: the second by its line, the
    /// first by its English name.
    @Test(arguments: Command.allCases)
    func control_twoEntriesOfOneNamespaceWithOneYiddishNameAreRefused(command: Command) throws {
        let yiddish = Words.j(Words.show, Words.take)
        for namespace in ["Main", "Main.Box"] {
            let got = try Self.run(
                command, source: Self.reviewProgram, entries: [(namespace, "overTake", yiddish), (namespace, "showTake", yiddish)])
            Self.expectRefused(got, lines: [4], names: ["overTake"], "\(namespace), \(command)")
        }
    }

    /// A dictionary without such a pair works as before. A hand-made entry that gives the own name
    /// a Yiddish name of its own: `to-yiddish` writes it so and says nothing about a compound,
    /// `to-english` gives the English file back, `verify` passes, both `to-hybrid` runs write their
    /// file, the dictionary is untouched, and the program compiled from Mode B prints what the
    /// English one prints. And an entry for the compound entry's own English name, written as the
    /// compound, is no pair.
    @Test func control_aDictionaryWithoutSuchAPairWorksAsBefore() throws {
        let dictionaries: [(name: String, entries: [(namespace: String, english: String, yiddish: String)], own: String?)] = [
            ("a name of its own", [("Main", "overTake", Words.j(Words.show, Words.take))], Words.j(Words.show, Words.take)),
            ("the entry's own English name", [("Main", "takeover", Self.compound)], nil),
            ("an entry about another name", [("Main", "showCount", Words.j(Words.count, Words.show))], nil),
        ]
        for dictionary in dictionaries {
            let work = try T0210.work("harmless")
            defer { try? FileManager.default.removeItem(at: work) }
            try T0189.writeLexicon(in: work, suggested: try Words.vocabulary(.two).suggested)
            try T0189.write(Self.reviewProgram, work.appending(path: "a/main.swift"))
            let file = try T0210.writeProjectDictionary(dictionary.entries, in: work.appending(path: "p"))
            let before = try T0189.bytes(file)
            let options = ["--lexicon", "lex", "--project", "p", "--module", "Main"]

            let toYiddish = try W08R.gikh(["to-yiddish", "a", "-o", "b"] + options, in: work)
            #expect(toYiddish.status == 0, "\(dictionary.name): \(toYiddish)")
            let modeB = T0189.bare((try? T0189.text(work.appending(path: "b/main.gikh"))) ?? "")
            #expect(T0206.places(of: Self.compound, in: modeB).count == 2, "\(dictionary.name): \(modeB.debugDescription)")
            if let own = dictionary.own {
                #expect(T0206.places(of: own, in: modeB).count == 2, "\(dictionary.name): \(modeB.debugDescription)")
                #expect(!T0189.contains(modeB, "overTake"), "\(dictionary.name): \(modeB.debugDescription)")
                #expect(T0206.lines(toYiddish.standardError, holding: "overTake").isEmpty, "\(dictionary.name): \(toYiddish)")
            }
            let toEnglish = try W08R.gikh(["to-english", "b", "-o", "back"] + options, in: work)
            #expect(toEnglish.status == 0, "\(dictionary.name): \(toEnglish)")
            #expect(
                (try? T0189.bytes(work.appending(path: "back/main.swift"))) == Array(Self.reviewProgram.utf8),
                "\(dictionary.name): A→B→A is not byte-exact")
            let verified = try W08R.gikh(["verify", "b"], in: work)
            #expect(verified.status == 0, "\(dictionary.name): \(verified)")
            for input in ["a", "b"] {
                let toHybrid = try W08R.gikh(["to-hybrid", input, "-o", "c-\(input)"] + options, in: work)
                #expect(toHybrid.status == 0, "\(dictionary.name): to-hybrid \(input): \(toHybrid)")
                #expect(T0210.exists(work.appending(path: "c-\(input)/main.swift")), "\(dictionary.name): to-hybrid \(input) wrote no file")
            }
            #expect((try? T0189.bytes(file)) == before, "\(dictionary.name): the dictionary was changed")
            if let printed = try T0189.gikhPrints("b", in: work, dictionary.name) {
                expectScalars(printed, "2 1\n", "\(dictionary.name): the program compiled from Mode B prints")
            }
        }
    }

    /// The fixture is what it says: the lexicon passes its check, and without a dictionary each
    /// program is converted (the own name then stays English, task 0206).
    @Test func control_theProgramsAreConvertedWithoutADictionary() throws {
        #expect(try T0189.check(suggested: try Words.vocabulary(.two).suggested).status == 0)
        for c in Self.collisions {
            let work = try T0210.work("plain")
            defer { try? FileManager.default.removeItem(at: work) }
            try T0189.writeLexicon(in: work, suggested: try Words.vocabulary(.two).suggested)
            try T0189.write(c.source, work.appending(path: "a/main.swift"))
            try FileManager.default.createDirectory(at: work.appending(path: "p"), withIntermediateDirectories: true)
            let options = ["--lexicon", "lex", "--project", "p", "--module", "Main"]
            let toYiddish = try W08R.gikh(["to-yiddish", "a", "-o", "b"] + options, in: work)
            #expect(toYiddish.status == 0 && T0210.exists(work.appending(path: "b/main.gikh")), "\(c.name): \(toYiddish)")
            let toEnglish = try W08R.gikh(["to-english", "b", "-o", "back"] + options, in: work)
            #expect(toEnglish.status == 0, "\(c.name): \(toEnglish)")
            #expect((try? T0189.bytes(work.appending(path: "back/main.swift"))) == Array(c.source.utf8), "\(c.name): A→B→A is not byte-exact")
        }
    }
}
