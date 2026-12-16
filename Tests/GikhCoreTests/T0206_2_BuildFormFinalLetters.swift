// Task 0212 (D-0162 item 1) replaces the tests of D-0158 item 1 that were here: the BUILD makes no
// last-letter check. `gikh compile`, `gikh to-hybrid` and `gikh transpile-for-build` do not refuse
// a name for how it is spelled; `נעצ` and `נעץ` are two different names to them. What stays is
// `gikh fmt` (it rewrites a non-final last letter to the final form unless the lexicon entry is
// marked non-final; a one-letter name keeps its letter), `gikh verify` (it reports the spelling)
// and the rule that `fmt` never joins two different names (T0206_3).
//
// The file keeps the name of task 0206 (the active copy and the held copy were corrected in place).
// Tests of the withdrawn rule without a counterpart are removed: the refusal's message naming the
// final form, and "the build accepts exactly what fmt leaves" (T0210_1).
//
// Measured on the tree that still has the check (evidence/W09/0212-red-run.log): the tests named
// `control_…` pass, every other test fails.

import Foundation
import GikhCore
import Testing

@Suite struct T0206_2_BuildFormFinalLetters {

    /// Made-up words that end in ך ם ן ף ץ (the words of T0189_1_FinalForms).
    static let madeUp = T0189_1_FinalForms.madeUp

    /// One name with one word typed non-final, and the same name in official form.
    struct Typing: Sendable, CustomTestStringConvertible {
        var shape: String
        var official: String
        var typed: String
        var testDescription: String { "\(shape) \(typed)" }
    }

    static let typings: [Typing] = madeUp.flatMap { word -> [Typing] in
        let v = T0189.values(word)
        let nonFinal = T0189.string(Array(v.dropLast()) + [T0189.nonFinalOfFinal[v[v.count - 1]]!])
        return [
            Typing(shape: "alone", official: word, typed: nonFinal),
            Typing(shape: "before a maqaf", official: word + T0189.maqaf + "אבג", typed: nonFinal + T0189.maqaf + "אבג"),
            Typing(shape: "after a maqaf", official: "אבג" + T0189.maqaf + word, typed: "אבג" + T0189.maqaf + nonFinal),
            Typing(shape: "capitalized", official: T0189.gershayim + word, typed: T0189.gershayim + nonFinal),
        ]
    }

    /// A program with the name `name`, declared on line 2 and used on line 3; it prints `1 2`.
    static func program(_ name: String) throws -> String {
        "\(try T0206.letWord()) הוז = 1\n\(try T0206.letWord()) \(name) = 2\n\(try T0206.printWord())(הוז, \(name))\n"
    }

    /// The file in `gikh fmt` form with the name typed non-final wherever it stands: every byte
    /// but the one letter is what `fmt` writes, so the only thing a build can refuse is the letter.
    static func typedFile(_ typing: Typing) throws -> String {
        let official = try T0206.official(try program(typing.official))
        try #require(T0189.same(T0189.bare(official), try program(typing.official)), "fmt changed a word of the official file")
        let typed = T0206.replacing(typing.official, with: typing.typed, in: official)
        try #require(T0206.places(of: typing.typed, in: typed).count == 2)
        return typed
    }

    /// True if `output` names a place inside the typed name, on the line of its declaration or of
    /// its use.
    static func saysWhere(_ output: String, _ typing: Typing, in text: String) -> Bool {
        T0206.mentionsAPlace(of: typing.typed, in: text, file: "x.gikh", output: output)
    }

    // MARK: The build accepts it

    /// `gikh compile` takes the file whose name ends in a non-final letter: the program is built
    /// and prints `1 2`.
    @Test(arguments: typings)
    func compileAcceptsAWordNotInItsFinalForm(typing: Typing) throws {
        let work = try T0206.work("build")
        defer { try? FileManager.default.removeItem(at: work) }
        try T0189.write(try Self.typedFile(typing), work.appending(path: "x.gikh"))
        let result = try W08R.gikh(["compile", "x.gikh", "-o", "program"], in: work)
        #expect(result.status == 0, "\(typing): \(result)")
        #expect(FileManager.default.fileExists(atPath: work.appending(path: "program").path), "\(typing): no program was built")
        guard FileManager.default.fileExists(atPath: work.appending(path: "program").path) else { return }
        let ran = try W08R.run(work.appending(path: "program"), [], in: work)
        expectScalars(ran.standardOutput, "1 2\n", "\(typing): the program prints")
    }

    @Test(arguments: typings)
    func toHybridAcceptsAWordNotInItsFinalForm(typing: Typing) throws {
        let work = try T0206.work("hybrid")
        defer { try? FileManager.default.removeItem(at: work) }
        try T0189.write(try Self.typedFile(typing), work.appending(path: "x.gikh"))
        let result = try W08R.gikh(["to-hybrid", "x.gikh", "-o", "c"], in: work)
        #expect(result.status == 0, "\(typing): \(result)")
        #expect(FileManager.default.fileExists(atPath: work.appending(path: "c/x.swift").path), "\(typing): Mode C was not written")
    }

    @Test(arguments: typings)
    func transpileForBuildAcceptsAWordNotInItsFinalForm(typing: Typing) throws {
        let work = try T0206.work("plugin")
        defer { try? FileManager.default.removeItem(at: work) }
        try T0189.write(try Self.typedFile(typing), work.appending(path: "x.gikh"))
        let result = try W08R.gikh(["transpile-for-build", "x.gikh", "out.swift"], in: work)
        #expect(result.status == 0, "\(typing): \(result)")
        #expect(FileManager.default.fileExists(atPath: work.appending(path: "out.swift").path), "\(typing): Mode C was not written")
    }

    // MARK: Two names that differ only in the form of the last letter are two names

    /// The program declares `<official>` as 1 and the same word typed with a non-final last letter
    /// as 2 and prints both (the second name stands in the shapes of `typings`: alone, before and
    /// after a maqaf, capitalized). The file has the build form (`fmt` markers) but is not what
    /// `gikh fmt` writes: `fmt` would refuse it (it would join the two names). `compile` builds it
    /// and the program prints two different values.
    static func twoNamesFile(_ typing: Typing, typedFirst: Bool = false) throws -> String {
        let other = "הוז"
        let letWord = try T0206.letWord()
        let printWord = try T0206.printWord()
        let (first, second) = typedFirst ? (other, typing.official) : (typing.official, other)
        let source = "\(letWord) \(first) = 1\n\(letWord) \(second) = 2\n\(printWord)(\(first), \(second))\n"
        let official = try T0206.official(source)
        try #require(T0189.same(T0189.bare(official), source), "fmt changed a word of the official file")
        try #require(T0206.places(of: other, in: official).count == 2)
        let typed = T0206.replacing(other, with: typing.typed, in: official)
        try #require(T0206.places(of: typing.typed, in: typed).count == 2)
        try #require(T0206.places(of: typing.official, in: typed).count == 2)
        return typed
    }

    @Test(arguments: typings)
    func twoNamesThatDifferOnlyInTheLastLetterAreTwoNames(typing: Typing) throws {
        let work = try T0206.work("two-names")
        defer { try? FileManager.default.removeItem(at: work) }
        try T0189.write(try Self.twoNamesFile(typing), work.appending(path: "x.gikh"))
        let printed = try #require(try T0189.gikhPrints("x.gikh", in: work, "\(typing)"))
        expectScalars(printed, "1 2\n", "\(typing): the program prints")
    }

    /// The same with the typed spelling declared first: the values go with the spellings.
    @Test(arguments: madeUp)
    func twoNamesThatDifferOnlyInTheLastLetterAreTwoNamesInEitherOrder(word: String) throws {
        let work = try T0206.work("two-names-order")
        defer { try? FileManager.default.removeItem(at: work) }
        let typing = try #require(Self.typings.first { $0.shape == "alone" && T0189.same($0.official, word) })
        try T0189.write(try Self.twoNamesFile(typing, typedFirst: true), work.appending(path: "x.gikh"))
        let printed = try #require(try T0189.gikhPrints("x.gikh", in: work, "\(typing), typed first"))
        expectScalars(printed, "1 2\n", "\(typing): the program prints")
    }

    /// `to-hybrid` and `transpile-for-build` take the same file and write their output.
    @Test(arguments: madeUp)
    func theOtherBuildCommandsTakeTwoNamesThatDifferOnlyInTheLastLetter(word: String) throws {
        let work = try T0206.work("two-names-other")
        defer { try? FileManager.default.removeItem(at: work) }
        let typing = try #require(Self.typings.first { $0.shape == "alone" && T0189.same($0.official, word) })
        try T0189.write(try Self.twoNamesFile(typing), work.appending(path: "x.gikh"))
        let hybrid = try W08R.gikh(["to-hybrid", "x.gikh", "-o", "c"], in: work)
        #expect(hybrid.status == 0, "\(typing): \(hybrid)")
        let swift = work.appending(path: "c/x.swift")
        #expect(FileManager.default.fileExists(atPath: swift.path), "\(typing): Mode C was not written")
        let plugin = try W08R.gikh(["transpile-for-build", "x.gikh", "out.swift"], in: work)
        #expect(plugin.status == 0, "\(typing): \(plugin)")
        #expect(FileManager.default.fileExists(atPath: work.appending(path: "out.swift").path), "\(typing): Mode C was not written")
    }

    // MARK: Controls (pass on the tree with the check)

    /// `verify` still reports the word at its place and fails: a spelling style is `verify`'s and
    /// `fmt`'s business, not the build's (D-0162 item 1).
    @Test(arguments: typings)
    func control_verifyReportsAWordNotInItsFinalForm(typing: Typing) throws {
        let work = try T0206.work("verify")
        defer { try? FileManager.default.removeItem(at: work) }
        let text = try Self.typedFile(typing)
        try T0189.write(text, work.appending(path: "x.gikh"))
        let result = try W08R.gikh(["verify", "x.gikh"], in: work)
        #expect(result.status == 1, "\(typing): \(result)")
        #expect(Self.saysWhere(result.standardOutput, typing, in: text), "\(typing): the word's place is not named: \(result)")
    }

    /// `gikh fmt` still rewrites the typed file to the official one (exit 0, the bytes of the file
    /// in official form), and what it writes is accepted by the build as before.
    @Test(arguments: typings)
    func control_fmtStillRewritesTheLastLetterToTheFinalForm(typing: Typing) throws {
        let text = try Self.typedFile(typing)
        let official = try T0206.official(try Self.program(typing.official))
        let got = try T0206.fmt(text)
        #expect(got.result.status == 0, "\(typing): \(got.result)")
        #expect(Array(got.text.utf8) == Array(official.utf8), "\(typing): fmt of the typed file is not fmt of the official file")
    }

    /// The same files in official form are built by all three commands and print `1 2`: what the
    /// tests above accept is the one letter.
    @Test func control_theOfficialFormIsBuilt() throws {
        let work = try T0206.work("official")
        defer { try? FileManager.default.removeItem(at: work) }
        let names = Self.typings.map(\.official)
        let letWord = try T0206.letWord()
        let source =
            names.enumerated().map { "\(letWord) \($1) = \($0)\n" }.joined()
            + "\(try T0206.printWord())(\(names.joined(separator: ", ")))\n"
        let text = try T0206.official(source)
        try #require(T0189.same(T0189.bare(text), source))
        try T0189.write(text, work.appending(path: "x.gikh"))
        let printed = try #require(try T0189.gikhPrints("x.gikh", in: work, "the official form"))
        expectScalars(printed, names.indices.map(String.init).joined(separator: " ") + "\n", "the program prints")
        let hybrid = try W08R.gikh(["to-hybrid", "x.gikh", "-o", "c"], in: work)
        #expect(hybrid.status == 0, "\(hybrid)")
        let plugin = try W08R.gikh(["transpile-for-build", "x.gikh", "out.swift"], in: work)
        #expect(plugin.status == 0, "\(plugin)")
        #expect(FileManager.default.fileExists(atPath: work.appending(path: "out.swift").path))
    }

    /// A name of one letter is the letter itself (D-0156 item 1), and so is a word of one letter
    /// inside a longer name: `fmt` leaves them, `verify` accepts them and the build takes them.
    @Test func control_aWordOfOneLetterKeepsItsLetterAndIsBuilt() throws {
        let work = try T0206.work("one-letter")
        defer { try? FileManager.default.removeItem(at: work) }
        // The five letters alone; then each as a word of a longer name: last, first, in the middle.
        var names = ["כ", "מ", "נ", "פ", "צ"]
        names += ["בלאן" + T0189.maqaf + "מ", "נ" + T0189.maqaf + "בלאן", "בלאן" + T0189.maqaf + "צ" + T0189.maqaf + "גד"]
        names += [T0189.gershayim + "כ", "פ" + T0189.maqaf + "כ", "מ_נ", "צ2"]
        let letWord = try T0206.letWord()
        let source =
            names.enumerated().map { "\(letWord) \($1) = \($0)\n" }.joined()
            + "\(try T0206.printWord())(\(names.joined(separator: ", ")))\n"
        let text = try T0206.official(source)
        expectScalars(T0189.bare(text), source, "the file after fmt, without markers:")
        try T0189.write(text, work.appending(path: "x.gikh"))
        let verified = try W08R.gikh(["verify", "x.gikh"], in: work)
        #expect(verified.status == 0, "\(verified)")
        let printed = try #require(try T0189.gikhPrints("x.gikh", in: work, "one-letter words"))
        expectScalars(printed, names.indices.map(String.init).joined(separator: " ") + "\n", "the program prints")
        let hybrid = try W08R.gikh(["to-hybrid", "x.gikh", "-o", "c"], in: work)
        #expect(hybrid.status == 0, "\(hybrid)")
        let plugin = try W08R.gikh(["transpile-for-build", "x.gikh", "out.swift"], in: work)
        #expect(plugin.status == 0, "\(plugin)")
    }

    /// An entry marked `non-final: true` is in official form as it is spelled, and its final
    /// typing is not. No command reads a mark from a fixture lexicon (the compiled lexicon marks no
    /// entry), so this goes through `Verifier` with the spelling table generated from one.
    @Test func control_aMarkedEntryIsInOfficialFormAsItIsSpelled() throws {
        let km = "ק\u{05F4}מ"
        let lexicon = try T0189.loadLexicon(suggested: [
            T0189.entry(km, "KM", T0189.nonFinalMark), T0189.entry("קמ", "km", T0189.nonFinalMark), T0189.entry("מנין", "count"),
        ])
        let spellings = SpellingTable.generate(from: lexicon)
        let verifier = Verifier(keywords: .compiled, spellings: spellings, fallbacks: .builtIn)
        let letWord = try T0206.letWord()
        let official = "\(letWord) קמ = 1\n\(letWord) קמ\(T0189.maqaf)מנין = 2\n\(letWord) \(km) = 3\n"
        let formatted = try ModeBFormatter.format(official, spellings: spellings, keywords: .compiled).text
        expectScalars(T0189.bare(formatted), official, "fmt of the official text, without markers:")
        #expect(verifier.verify(formatted, gikhPath: "x.gikh").isEmpty, "\(verifier.verify(formatted, gikhPath: "x.gikh"))")
        // The first name typed with a final letter: reported on line 1.
        let typed = T0206.replacing("קמ = 1", with: "קם = 1", in: formatted)
        let problems = verifier.verify(typed, gikhPath: "x.gikh")
        #expect(problems.contains { $0.position.line == 1 }, "\(problems)")
        #expect(!problems.contains { $0.position.line != 1 }, "\(problems)")
    }

    @Test func control_theTypingsAreWhatTheySay() {
        #expect(Self.typings.count == 20)
        for typing in Self.typings {
            #expect(typing.official.unicodeScalars.count == typing.typed.unicodeScalars.count)
            #expect(!T0189.same(typing.official, typing.typed))
        }
    }
}
