// HELD (task 0091): these tests compile today but fail until the fix lands (they pin behaviour the
// code does not have yet), so they are not active, to keep `swift test` green at head. To
// activate, copy this file unchanged to Tests/GikhCoreTests/W06_11_SmallPoints.swift and add
// scripts/test-counts/W06-0091-small-points holding 8 (a recorded lock change, with the fix).
//
// W06_11_: the small points of the W06 review (task 0091; evidence/W06/review.md N2, N4;
// evidence/W06/review-2.md N2 / the 0089 implementation report §7 note 1). F5 is a command-line
// behaviour and is checked by scripts/checks/W06.9.sh; N1 is a decision (no test here).
// Report: evidence/W06/0091-tests-report.md.
//
// 1. N2: availability platform names (`macOS`, `iOS`, `watchOS`, `visionOS`, `tvOS`, `macCatalyst`,
//    `iOSApplicationExtension`, `swift`) in `@available(…)`, `#available(…)`, `#unavailable(…)` and
//    `@backDeployed(before: …)` are written as they are by A→B, with no warning, even when the
//    lexicon has every word of them (the fixture lexicon has mac, OS, i, watch, vision, tv, catalyst,
//    swift, application). The same identifiers elsewhere (`let macOS = 1`) are ordinary names and
//    are translated. They come back from B→A and reach Mode C unchanged.
// 2. N4: a project dictionary that is `format: 1` and an empty `names:` loads, with no entries; in
//    particular the writer's own skeleton, `ProjectDictionary.appending([], to: nil)`.
// 3. B→A's `ABWarning` positions are positions in the input (AB §7: "the start of the name in the
//    input file"), also when the input is not in fmt form (no markers; a recorded spelling variant
//    that fmt rewrites to a longer word before the warned name).
//
// Fixtures: Tests/Fixtures/W06/small-points (lexicon/, mode-a/availability.swift), the store and
// compounds fixtures of the W06 suites (read only).

import Foundation
import Testing
import GikhCore

/// Helpers of the W06_11_ suite.
enum SP {
    static func lexicon() throws -> Lexicon {
        func file(_ name: String) throws -> SourceText {
            SourceText(text: try W06.rawText("small-points/lexicon/\(name)"), file: name)
        }
        return try Lexicon.load(canonical: file("canonical.yaml"), suggested: file("suggested.yaml"), candidates: file("candidates.yaml"))
    }

    static func keywords() throws -> KeywordTable { try KeywordTable.generate(from: try lexicon()).table }

    static func dictionaries() throws -> ABDictionaries {
        let lexicon = try lexicon()
        return ABDictionaries(
            keywords: try KeywordTable.generate(from: lexicon).table, lexicon: lexicon, bibliotek: [], project: [],
            macrosAndSelectors: [], spellings: SpellingTable.generate(from: lexicon))
    }

    static func availabilityModeA() throws -> String { try W06.rawText("small-points/mode-a/availability.swift") }

    /// `text` without the five bidi markers.
    static func stripped(_ text: String) -> String {
        String(String.UnicodeScalarView(text.unicodeScalars.filter { !BidiMarker.isMarker($0) }))
    }

    static let platformNames = [
        "macOS", "iOS", "watchOS", "visionOS", "tvOS", "macCatalyst", "iOSApplicationExtension", "swift",
    ]

    /// `(line, column)` of a warning line `<file>:<line>:<column>: …`.
    static func lineColumn(_ line: String) -> (Int, Int)? {
        let parts = line.split(separator: ":", maxSplits: 3, omittingEmptySubsequences: false)
        guard parts.count == 4, let l = Int(parts[1]), let c = Int(parts[2]) else { return nil }
        return (l, c)
    }
}

@Suite struct W06_11_SmallPoints {

    // MARK: 1. N2: platform names in availability

    @Test func theFixtureLexiconTranslatesThePlatformWordsElsewhere() throws {
        // Precondition: the words are there, so a word-by-word conversion would translate them.
        let a = try AToB.transpile("let macOS = 1\nlet iOS = macOS\n", module: "App", dictionaries: try SP.dictionaries())
        let mac = "\u{05DE}\u{05E2}\u{05E7}\u{05BE}\u{05D0}\u{05E1}"  // מעק־אס
        let i = "\u{05D0}\u{05D9}\u{05BE}\u{05D0}\u{05E1}"  // אי־אס
        W06.expectBytes(
            SP.stripped(a.text), "\u{05DC}\u{05D0}\u{05D6} \(mac) = 1\n\u{05DC}\u{05D0}\u{05D6} \(i) = \(mac)\n",
            "A→B of ordinary names macOS and iOS (markers removed)")
        #expect(a.warnings.isEmpty, "\(W06.warningLines(a.warnings, file: "a.swift"))")
    }

    @Test func aToBWritesPlatformNamesInAvailabilityAsTheyAre() throws {
        let a = try AToB.transpile(try SP.availabilityModeA(), module: "App", dictionaries: try SP.dictionaries())
        let out = SP.stripped(a.text)
        let available = "#\u{05E4}\u{05D0}\u{05E8}\u{05D0}\u{05DF}"  // #פאראן
        let unavailable = "#\u{05E0}\u{05D9}\u{05E9}\u{05D8}\u{05D0}"  // #נישטא
        let expectedPieces = [
            "(macOS 27, iOS 26, watchOS 26, visionOS 26, tvOS 26, macCatalyst 26, *)\n",
            "(macOS, introduced: 27, deprecated: 28, message: \"old\")\n",
            "(iOSApplicationExtension, unavailable)\n",
            "(swift 6)\n",
            "(before: macOS 27, iOS 26)\n",
            "\(available)(macOS 27, iOS 26, *) {\n",
            "\(unavailable)(watchOS 26) {\n",
            "\(available)(visionOS 26, *) ",
        ]
        for piece in expectedPieces {
            #expect(W06.contains(out, piece), "A→B output (markers removed) lacks \(W06.fp(piece)):\n\(out)")
        }
        // The ordinary names in the same file are translated.
        let mac = "\u{05DE}\u{05E2}\u{05E7}\u{05BE}\u{05D0}\u{05E1}"
        #expect(W06.contains(out, "\u{05DC}\u{05D0}\u{05D6} \(mac) = 1\n"), "let macOS = 1 is not translated:\n\(out)")
    }

    @Test func noAToBWarningNamesAPlatform() throws {
        let a = try AToB.transpile(try SP.availabilityModeA(), module: "App", dictionaries: try SP.dictionaries())
        for line in W06.warningLines(a.warnings, file: "availability.swift") {
            for name in SP.platformNames {
                #expect(!W06.contains(line, "\"\(name)\""), "a warning names the platform \(name): \(line)")
            }
        }
    }

    @Test func availabilityRoundTripsAndModeCKeepsThePlatformNames() throws {
        let d = try SP.dictionaries()
        let modeA = try SP.availabilityModeA()
        let b = try AToB.transpile(modeA, module: "App", dictionaries: d)
        let back = try BToA.transpile(b.text, gikhPath: "availability.gikh", module: "App", dictionaries: d, index: nil)
        W06.expectBytes(back.text, modeA, "A→B→A of availability.swift")
        #expect(back.warnings.isEmpty, "\(W06.warningLines(back.warnings, file: "availability.gikh"))")
        let c = try BToC.transpile(
            b.text, gikhPath: "/fixtures/W06/small-points/availability.gikh",
            dictionaries: ModeCDictionaries(keywords: try SP.keywords(), fallbacks: try FallbackTable(entries: [])))
        for piece in [
            "#available(macOS 27, iOS 26, *) {\n", "#unavailable(watchOS 26) {\n", "#available(visionOS 26, *) ",
            "(macOS 27, iOS 26, watchOS 26, visionOS 26, tvOS 26, macCatalyst 26, *)\n", "(before: macOS 27, iOS 26)\n",
        ] {
            #expect(W06.contains(c.text, piece), "Mode C lacks \(W06.fp(piece)):\n\(c.text)")
        }
    }

    // MARK: 2. N4: an empty project dictionary

    static let emptyDictionaries = [
        "format: 1\nnames:\n",
        "format: 1\nnames:\n# none yet\n",
        "format: 1\nnames: # none yet\n",
        "# the project's names\nformat: 1\nnames:\n\n",
    ]

    @Test(arguments: emptyDictionaries)
    func aProjectDictionaryWithAnEmptyNamesLoadsWithNoEntries(_ text: String) throws {
        let map = try ProjectDictionary.load(SourceText(text: text, file: ProjectDictionary.fileName))
        #expect(map.entries.isEmpty)
    }

    @Test func theWritersOwnSkeletonLoadsAndCanBeAppendedTo() throws {
        let skeleton = try ProjectDictionary.appending([], to: nil)
        #expect(try ProjectDictionary.load(SourceText(text: skeleton, file: ProjectDictionary.fileName)).entries.isEmpty)
        let appended = try ProjectDictionary.appending(try W06.storeAdditions(), to: skeleton)
        W06.expectBytes(appended, try W06.rawText(W06.projectDictionaryFixture), "appending the store's entries to the skeleton")
        #expect(try ProjectDictionary.load(SourceText(text: appended, file: ProjectDictionary.fileName)).entries.count == 2)
    }

    // MARK: 3. B→A warnings at their place in the input

    /// Each warning's line:column must be where its name starts in `input`, and its offsets must
    /// point there too.
    private func expectAtTheirPlace(
        _ warnings: [ABWarning], in input: String, names: [String], sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        let scalars = Array(input.unicodeScalars)
        let lines = W06.lines(input)
        #expect(warnings.count == names.count, "\(W06.warningLines(warnings, file: "main.gikh"))", sourceLocation: sourceLocation)
        for (warning, name) in zip(warnings, names) {
            let p = warning.position
            let pin = Array(name.unicodeScalars)
            guard p.line >= 1, p.line <= lines.count else {
                Issue.record("line \(p.line) is outside the input", sourceLocation: sourceLocation)
                continue
            }
            let line = Array(lines[p.line - 1].unicodeScalars)
            let atColumn = p.column >= 1 && p.column - 1 + pin.count <= line.count && Array(line[(p.column - 1)..<(p.column - 1 + pin.count)]) == pin
            #expect(atColumn, "\(warning.line(file: "main.gikh")): \(W06.fp(name)) does not start at that line:column of the input", sourceLocation: sourceLocation)
            let atOffset = p.offset >= 0 && p.offset + pin.count <= scalars.count && Array(scalars[p.offset..<(p.offset + pin.count)]) == pin
            #expect(atOffset, "offset \(p.offset) of \(warning.line(file: "main.gikh")) is not where \(W06.fp(name)) starts in the input", sourceLocation: sourceLocation)
            let utf8Prefix = String(String.UnicodeScalarView(scalars[0..<min(max(p.offset, 0), scalars.count)])).utf8.count
            #expect(p.utf8Offset == utf8Prefix, "utf8Offset \(p.utf8Offset), expected \(utf8Prefix)", sourceLocation: sourceLocation)
        }
    }

    @Test func storeWarningsOfAnInputWithNoMarkersAreAtTheirPlaceInTheInput() throws {
        let golden = try W06.modeB("store/main.gikh.expected")
        let input = SP.stripped(golden)
        let d = try W06.dictionaries(project: try W06.storeEntries())
        // Precondition: the input is not in fmt form, and fmt makes it the golden file.
        #expect(!W06.sameBytes(input, golden))
        W06.expectBytes(
            try ModeBFormatter.format(input, spellings: try W06.spellings(), keywords: try W06.keywords()).text, golden,
            "fmt of the store's Mode B with its markers removed")

        let a = try BToA.transpile(input, gikhPath: W06.storeGikhPath, module: W06.storeModule, dictionaries: d, index: nil)
        let formatted = try BToA.transpile(golden, gikhPath: W06.storeGikhPath, module: W06.storeModule, dictionaries: d, index: nil)
        W06.expectBytes(a.text, formatted.text, "B→A of the unformatted and of the formatted store")
        // The fmt-form positions are 19:25, 20:27, 21:45, 21:69 (W06.storeAmbiguityWarnings); each line
        // of the golden file starts with two markers and has no other marker before these names.
        let expected = W06.storeAmbiguityWarnings.map { line -> String in
            guard let (l, c) = SP.lineColumn(line) else { return line }
            return line.replacingOccurrences(of: "main.gikh:\(l):\(c):", with: "main.gikh:\(l):\(c - 2):")
        }
        W06.expectLines(W06.warningLines(a.warnings, file: "main.gikh"), expected, "B→A of the store with no markers")
        #expect(
            W06.warningLines(a.warnings, file: "main.gikh").compactMap(SP.lineColumn).map { "\($0.0):\($0.1)" }
                == ["19:23", "20:25", "21:43", "21:67"])
        let pun = "\u{05E4}\u{05D5}\u{05DF}"  // פון, the label of each warning
        expectAtTheirPlace(a.warnings, in: input, names: [pun, pun, pun, pun])
        // The formatted input keeps its fmt-form positions.
        W06.expectLines(W06.warningLines(formatted.warnings, file: "main.gikh"), W06.storeAmbiguityWarnings, "B→A of the formatted store")
    }

    @Test func aWarningAfterAWordFmtRespellsIsAtItsPlaceInTheInput() throws {
        // `צאל` is a recorded variant of `צאָל` (one scalar longer) in the compounds table; `זאך` has
        // no English. In the input (no markers) `זאך` starts at 1:11 and 2:5.
        let input = "\u{05DC}\u{05D0}\u{05D6} \u{05E6}\u{05D0}\u{05DC} = \u{05D6}\u{05D0}\u{05DA}\n"
            + "\u{05DC}\u{05D0}\u{05D6} \u{05D6}\u{05D0}\u{05DA} = 1\n"
        let d = try CP.dictionaries(project: [])
        let formatted = try ModeBFormatter.format(input, spellings: try CP.spellings(), keywords: try CP.keywords())
        #expect(formatted.changes.count == 1, "precondition: fmt respells exactly one word")
        let a = try BToA.transpile(input, gikhPath: "c.gikh", module: "Shop", dictionaries: d, index: nil)
        let zakh = "\u{05D6}\u{05D0}\u{05DA}"
        #expect(
            W06.warningLines(a.warnings, file: "c.gikh").compactMap(SP.lineColumn).map { "\($0.0):\($0.1)" } == ["1:11", "2:5"],
            "\(W06.warningLines(a.warnings, file: "c.gikh"))")
        expectAtTheirPlace(a.warnings, in: input, names: [zakh, zakh])
    }
}
