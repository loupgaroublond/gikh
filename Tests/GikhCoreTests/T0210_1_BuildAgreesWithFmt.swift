// Task 0210, ruling 1 on the second review (evidence/W09/0206-review.md F1): the build and
// `gikh fmt` agree on the last letter of a word.
//
// - What `gikh verify` passes and `gikh fmt` leaves unchanged, `gikh compile`,
//   `gikh transpile-for-build` and `gikh to-hybrid` accept. On the reviewed tree they refuse the
//   one recorded variant of a keyword's word that ends in a bare letter, `fmt` keeps it as a name
//   (the review's name, the unpointed spelling of the word of `associatedtype`), and the advice of
//   the refusal ("run: gikh fmt") changes nothing.
// - Where the build does refuse a last letter, the official form it names is the one `gikh fmt`
//   writes for that word. On the reviewed tree it names the word with a final letter for the
//   seven recorded variants that end in a bare פ, while `fmt` writes the pointed spelling.
//
// The words are read from the compiled tables when the tests run; none is typed here. The lists a
// parameterized test runs over are computed with the library formatter (the code `gikh fmt` runs),
// and every test asks the `gikh fmt` command again before it asks the build.
//
// Measured on 4cdba7ab (evidence/W09/0210-red-run.log): the tests named `control_…` pass, every
// other test fails, the parameterized ones in every argument.

import Foundation
import GikhCore
import Testing

@Suite struct T0210_1_BuildAgreesWithFmt {

    /// One word typed as a name: between backticks or as it is.
    struct Name: Hashable, Sendable, CustomTestStringConvertible {
        var word: String
        var backticked: Bool
        var typed: String { backticked ? "`\(word)`" : word }
        var testDescription: String { (backticked ? "in backticks " : "bare ") + word }
    }

    static func unticked(_ name: String) -> String {
        let v = T0189.values(name)
        if v.count >= 2, v.first == 0x60, v.last == 0x60 { return T0189.string(Array(v.dropFirst().dropLast())) }
        return name
    }

    // MARK: The words

    /// What the library formatter with the compiled tables writes for the name `typed` (markers
    /// left out), nil if it throws. Only for choosing the arguments below.
    static func libraryFmt(_ typed: String) -> String? {
        guard let letWord = KeywordTable.compiled.yiddish(forEnglish: "let"),
            let formatted = try? ModeBFormatter.format("\(letWord) \(typed) = 1\n", spellings: .compiled, keywords: .compiled)
        else { return nil }
        let line = T0189.values(T0189.bare(formatted.text))
        let prefix = T0189.values(letWord + " ")
        let suffix = T0189.values(" = 1\n")
        guard line.count >= prefix.count + suffix.count else { return nil }
        return T0189.string(Array(line[prefix.count..<(line.count - suffix.count)]))
    }

    /// The recorded variants of one word that end in a bare כ מ נ פ צ.
    static let variantsEndingBare: [String] = SpellingTable.compiled.rows.map(\.variant).filter {
        T0210.isOneWord($0) && T0210.endsInABareNonFinalLetter($0)
    }

    /// Those of them that `fmt` leaves as typed in backticks: a variant of a keyword's word, kept
    /// as a name. One today.
    static let leftByFmt: [String] = variantsEndingBare.filter { word in
        libraryFmt("`\(word)`").map { T0189.same($0, "`\(word)`") } ?? false
    }

    /// Those of them that `fmt` rewrites to something else than the word with a final last letter
    /// (a pointed letter). Seven today.
    static let rewrittenOtherwise: [String] = variantsEndingBare.filter { word in
        guard let written = libraryFmt("`\(word)`") else { return false }
        return !T0189.same(written, "`\(word)`") && !T0189.same(written, "`\(T0210.withFinalLastLetter(word))`")
    }

    static let leftNames: [Name] = leftByFmt.flatMap { [Name(word: $0, backticked: true), Name(word: $0, backticked: false)] }
    static let rewrittenNames: [Name] = rewrittenOtherwise.flatMap {
        [Name(word: $0, backticked: true), Name(word: $0, backticked: false)]
    }

    // MARK: What fmt leaves, the build takes

    /// A recorded variant of a keyword's word that ends in a bare letter and that `gikh fmt` does
    /// not change, as a name in backticks (which `gikh verify` passes) and without them: each of
    /// the three build commands accepts the file `fmt` leaves, and the compiled program prints.
    @Test(arguments: leftNames, T0210.BuildCommand.allCases)
    func theBuildTakesAVariantThatFmtLeaves(name: Name, command: T0210.BuildCommand) throws {
        let formatted = try T0210.fmt(name: name.typed)
        try #require(formatted.result.status == 0, "\(name): fmt: \(formatted.result)")
        try #require(T0189.same(formatted.name, name.typed), "\(name): fmt changed the name to \(formatted.name)")
        let built = try T0210.build(command, formatted.text)
        #expect(built.result.status == 0, "\(name), \(command): \(built.result)")
        #expect(built.wrote, "\(name), \(command): nothing was written")
        if command == .compile {
            #expect(built.printed.map { T0189.same($0, "1\n") } ?? false, "\(name): the program prints \(String(describing: built.printed))")
        }
    }

    // MARK: The form the build names is the one fmt writes

    /// A recorded variant that ends in a bare letter and that `gikh fmt` rewrites to a spelling
    /// other than "the last letter final": the build refuses it at its place (it does today), and
    /// the line that says so holds the spelling `fmt` writes as a word, and not the word with a
    /// final last letter, which nothing writes.
    @Test(arguments: rewrittenNames, T0210.BuildCommand.allCases)
    func theOfficialFormTheBuildNamesIsTheOneFmtWrites(name: Name, command: T0210.BuildCommand) throws {
        let formatted = try T0210.fmt(name: name.typed)
        try #require(formatted.result.status == 0, "\(name): fmt: \(formatted.result)")
        let written = Self.unticked(formatted.name)
        try #require(T0210.isOneWord(written) && !T0189.same(written, name.word), "\(name): fmt wrote \(formatted.name)")
        let text = try T0210.fileInFmtForm(typed: name.typed, formatted: formatted)
        let built = try T0210.build(command, text)
        #expect(built.result.status != 0, "\(name), \(command): \(built.result)")
        #expect(!built.wrote, "\(name), \(command): something was written")
        let said = Self.linesAtTheWord(built.result.standardError, name.word, in: text)
        #expect(!said.isEmpty, "\(name), \(command): the word's place is not named: \(built.result)")
        #expect(
            said.contains { T0210.holdsWord($0, written) },
            "\(name), \(command): the line does not name the spelling fmt writes (\(T0189.values(written).map(T0206.hex))): \(said)")
        let plain = T0210.withFinalLastLetter(name.word)
        #expect(
            !said.contains { T0210.holdsWord($0, plain) },
            "\(name), \(command): the line names \(T0189.values(plain).map(T0206.hex)), which fmt does not write: \(said)")
    }

    /// The lines of `output` that name a place inside an occurrence of `word` in `text` (file
    /// `x.gikh`, any occurrence, any of its scalars).
    static func linesAtTheWord(_ output: String, _ word: String, in text: String) -> [String] {
        let length = word.unicodeScalars.count
        return T0206.places(of: word, in: text).flatMap {
            T0210.lines(output, naming: "x.gikh", line: $0.line, columns: $0.column...($0.column + length - 1))
        }
    }

    // MARK: The property

    /// Every word the rule is checked for: every keyword's word of one word and, where it ends in a
    /// final letter, the same typed non-final; every recorded variant of one word; and a sample of
    /// the lexicon's other words (every tenth that ends in a final letter, as it is and typed
    /// non-final; every twentieth of the rest).
    static func universe() throws -> [Name] {
        var names: [Name] = []
        var seen = Set<[UInt32]>()
        func add(_ word: String, bare: Bool) {
            guard T0210.isOneWord(word), seen.insert(T0189.values(word)).inserted else { return }
            names.append(Name(word: word, backticked: true))
            if bare { names.append(Name(word: word, backticked: false)) }
        }
        for row in KeywordTable.compiled.rows where T0210.isOneWord(row.yiddish) {
            add(row.yiddish, bare: false)
            if let nonFinal = typedNonFinal(row.yiddish) { add(nonFinal, bare: false) }
        }
        // Without backticks too where that is another case: a variant of a keyword's word (fmt
        // keeps it as a name) and a word that ends in a bare letter.
        for row in SpellingTable.compiled.rows {
            add(row.variant, bare: T0206.isKeywordWord(row.official) || T0210.endsInABareNonFinalLetter(row.variant))
        }
        var final = 0
        var other = 0
        for entry in try T0189.realLexicon().entries where T0210.isOneWord(entry.yiddish) && !T0206.isKeywordWord(entry.yiddish) {
            if let nonFinal = typedNonFinal(entry.yiddish) {
                final += 1
                guard final % 10 == 0 else { continue }
                add(entry.yiddish, bare: true)
                add(nonFinal, bare: true)
            } else {
                other += 1
                if other % 20 == 0 { add(entry.yiddish, bare: true) }
            }
        }
        return names
    }

    /// What the rule found for one name: whether `fmt` left it, whether the build was expected to
    /// refuse it, and every way the rule does not hold for it.
    struct Finding: Sendable {
        var name: Name
        var left = false
        var refused = false
        var failures: [String] = []
        /// The file `fmt` leaves (only for a name `fmt` leaves).
        var text = ""
    }

    /// The rule, for one name. `fmt` accepts the file. If it leaves the name unchanged,
    /// `transpile-for-build` accepts the file `fmt` leaves (asked where the name ends in one of
    /// the ten letters, and for a tenth of the rest; `verify` and `to-hybrid` are asked for all
    /// such files together, see ``askTogether(_:)``). If the name ends in a bare כ מ נ פ צ
    /// and `fmt` rewrites it, `transpile-for-build` and `to-hybrid` refuse the file that is in
    /// `fmt` form but for that name, at the word's place, in a line that holds the spelling `fmt`
    /// writes. (`compile` is asked in the parameterized tests and in the controls: it runs the
    /// Swift compiler, too slow for every word.)
    static func finding(_ name: Name) throws -> Finding {
        var finding = Finding(name: name)
        let formatted = try T0210.fmt(name: name.typed)
        guard formatted.result.status == 0 else {
            finding.failures.append("fmt: \(formatted.result)")
            return finding
        }
        if T0189.same(formatted.name, name.typed) {
            finding.left = true
            finding.text = formatted.text
            // `transpile-for-build` takes most of a second for a file it accepts: asked for every
            // name whose last letter the rule could touch, and for every tenth of the others.
            if endsInALetterOfTheRule(name.word) || T0189.values(name.word).reduce(0, &+) % 10 == 0 {
                let built = try T0210.build(.transpileForBuild, formatted.text)
                if built.result.status != 0 || !built.wrote {
                    finding.failures.append("fmt leaves it and transpile-for-build refuses it: \(built.result)")
                }
            }
        } else if T0210.endsInABareNonFinalLetter(name.word) {
            finding.refused = true
            let written = unticked(formatted.name)
            let text = try T0210.fileInFmtForm(typed: name.typed, formatted: formatted)
            for command in [T0210.BuildCommand.transpileForBuild, .toHybrid] {
                let built = try T0210.build(command, text)
                if built.result.status == 0 || built.wrote { finding.failures.append("fmt rewrites it and \(command) takes it: \(built.result)") }
                let said = linesAtTheWord(built.result.standardError, name.word, in: text)
                if !said.contains(where: { T0210.holdsWord($0, written) }) {
                    finding.failures.append(
                        "\(command): no line at the word names what fmt writes (\(T0189.values(written).map(T0206.hex))): \(built.result)")
                }
            }
        }
        return finding
    }

    /// True if the last scalar of `word` is one of כ מ נ פ צ or of their final forms.
    static func endsInALetterOfTheRule(_ word: String) -> Bool {
        guard let last = T0189.values(word).last else { return false }
        return T0210.finalOfNonFinal[last] != nil || T0189.nonFinalOfFinal[last] != nil
    }

    /// `word` with its final last letter typed non-final, nil if it does not end in a final letter.
    static func typedNonFinal(_ word: String) -> String? {
        var v = T0189.values(word)
        guard let last = v.last, let nonFinal = T0189.nonFinalOfFinal[last] else { return nil }
        v[v.count - 1] = nonFinal
        return T0189.string(v)
    }

    /// `gikh verify` (the names in backticks) and `gikh to-hybrid` for the files `fmt` leaves, all
    /// in one directory and one call each (`to-hybrid` loads the lexicon: a second a call). Every
    /// file must pass `verify`; `to-hybrid` must exit 0 and write a Swift file for each. A failure
    /// goes to the files the output names, or to all of them when it names none.
    static func askTogether(_ findings: [Finding]) throws -> [Finding] {
        var findings = findings
        let left = findings.indices.filter { findings[$0].left }
        guard !left.isEmpty else { return findings }
        let work = try T0210.work("together")
        defer { try? FileManager.default.removeItem(at: work) }
        for index in left {
            try T0189.write(findings[index].text, work.appending(path: "h/n\(index).gikh"))
            if findings[index].name.backticked { try T0189.write(findings[index].text, work.appending(path: "v/n\(index).gikh")) }
        }
        let verified = try W08R.gikh(["verify", "v"], in: work)
        if verified.status != 0 {
            let output = verified.standardOutput + verified.standardError
            let named = left.filter { !T0210.lines(output, startingWith: "v/n\($0).gikh").isEmpty }
            for index in named.isEmpty ? left.filter({ findings[$0].name.backticked }) : named {
                let said = T0210.lines(output, startingWith: "v/n\(index).gikh").joined(separator: "\n")
                findings[index].failures.append("fmt leaves it and verify does not pass it: \(named.isEmpty ? output : said)")
            }
        }
        let hybrid = try W08R.gikh(["to-hybrid", "h", "-o", "c"], in: work)
        let missing = left.filter { !T0210.exists(work.appending(path: "c/n\($0).swift")) }
        if hybrid.status != 0 || !missing.isEmpty {
            let named = left.filter { !T0210.lines(hybrid.standardError, startingWith: "h/n\($0).gikh").isEmpty }
            for index in named.isEmpty ? left : named {
                let said = T0210.lines(hybrid.standardError, startingWith: "h/n\(index).gikh").joined(separator: "\n")
                findings[index].failures.append("fmt leaves it and to-hybrid refuses it: \(named.isEmpty ? "\(hybrid)" : said)")
            }
        }
        return findings
    }

    /// The rule over every word of ``universe()``, worked out once for the test and its control
    /// (some thousand runs of `gikh`): each name alone; then the files `fmt` leaves together,
    /// once all of them and once without the words that are red today (so that the control shows
    /// that `to-hybrid` takes the others).
    static let findings: Result<(all: [Finding], others: [Finding]), any Error> = Result {
        let alone = try universe().map(finding)
        return (try askTogether(alone), try askTogether(alone.filter { !isRedToday($0.name) }))
    }

    static func isRedToday(_ name: Name) -> Bool {
        (leftByFmt + rewrittenOtherwise).contains { T0189.same($0, name.word) }
    }

    /// The rule holds for every word of the universe.
    @Test func theBuildAndFmtAgreeOnTheLastLetterOfEveryWord() throws {
        let findings = try Self.findings.get().all
        for finding in findings {
            for failure in finding.failures { Issue.record("\(finding.name): \(failure)") }
        }
        #expect(findings.contains(where: \.left) && findings.contains(where: \.refused))
    }

    // MARK: Controls (pass on 4cdba7ab)

    /// The same rule over every word of the universe but the eight the two tests above are about:
    /// it holds today, so what is red is those words alone. Keywords' words, their kept variants
    /// and lexicon words are left; the words typed non-final are refused.
    @Test func control_theBuildAndFmtAgreeOnEveryOtherWord() throws {
        let findings = try Self.findings.get().others
        for finding in findings {
            for failure in finding.failures { Issue.record("\(finding.name): \(failure)") }
        }
        #expect(findings.filter(\.left).count >= 100, "\(findings.filter(\.left).count) names are left by fmt")
        #expect(findings.filter(\.refused).count >= 50, "\(findings.filter(\.refused).count) names end in a bare letter and are rewritten")
        #expect(findings.count >= 1000, "\(findings.count) names")
    }

    /// The lists are what they say, asked of the `gikh fmt` command: it leaves a word of the first
    /// list (in backticks and without, and then `verify` passes the name in backticks), and it
    /// rewrites a word of the second list to a word that is not the one with a final last letter.
    /// Neither list is empty.
    @Test func control_theListsAreWhatTheySay() throws {
        #expect(!Self.leftByFmt.isEmpty, "no recorded variant ends in a bare letter and is left by fmt")
        #expect(!Self.rewrittenOtherwise.isEmpty, "no recorded variant ends in a bare letter and is rewritten to a pointed spelling")
        for name in Self.leftNames {
            let formatted = try T0210.fmt(name: name.typed)
            #expect(formatted.result.status == 0, "\(name): \(formatted.result)")
            expectScalars(formatted.name, name.typed, "\(name): the name after fmt")
            // fmt of what fmt left changes nothing.
            let again = try T0206.fmt(formatted.text)
            #expect(again.result.status == 0 && Array(again.text.utf8) == Array(formatted.text.utf8), "\(name): fmt twice")
            #expect(T0206.isKeywordWord(SpellingTable.compiled.official(forVariant: name.word) ?? ""), "\(name): not a keyword's variant")
            if name.backticked {
                let work = try T0210.work("verify")
                defer { try? FileManager.default.removeItem(at: work) }
                try T0189.write(formatted.text, work.appending(path: "x.gikh"))
                let verified = try W08R.gikh(["verify", "x.gikh"], in: work)
                #expect(verified.status == 0, "\(name): \(verified)")
            }
        }
        for name in Self.rewrittenNames {
            let formatted = try T0210.fmt(name: name.typed)
            #expect(formatted.result.status == 0, "\(name): \(formatted.result)")
            let written = Self.unticked(formatted.name)
            expectScalars(written, SpellingTable.compiled.official(forVariant: name.word) ?? "", "\(name): what fmt writes")
            #expect(!T0189.same(written, T0210.withFinalLastLetter(name.word)), "\(name)")
            #expect(!T0210.holdsWord("\"\(T0210.withFinalLastLetter(name.word))\"", written), "\(name)")
        }
    }

    /// The official spelling of each word of the two lists is built by all three commands and the
    /// program prints: what the tests above ask about is the one letter.
    @Test func control_theOfficialSpellingsAreBuilt() throws {
        for word in Self.rewrittenOtherwise {
            let official = try #require(SpellingTable.compiled.official(forVariant: word))
            let formatted = try T0210.fmt(name: "`\(official)`")
            try #require(formatted.result.status == 0 && T0189.same(formatted.name, "`\(official)`"), "\(official): \(formatted.result)")
            for command in T0210.BuildCommand.allCases {
                let built = try T0210.build(command, formatted.text)
                #expect(built.result.status == 0 && built.wrote, "\(official), \(command): \(built.result)")
                if command == .compile { #expect(built.printed.map { T0189.same($0, "1\n") } ?? false, "\(official)") }
            }
        }
    }
}
