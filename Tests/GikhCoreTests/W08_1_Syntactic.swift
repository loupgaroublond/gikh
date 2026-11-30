// W08.1: `gikh scan` without a build resolves names from syntax only (TL §3.4).
// Plan: docs/w08-test-plan.md section 2.1. Fixtures: Tests/Fixtures/W08/scan.

import Foundation
import Testing
import GikhCore

@Suite struct W08_1_Syntactic {

    static func report() throws -> ScanReport {
        let source = SourceText(
            text: try W08.text("scan/NoteTool/Sources/NoteTool/NoteTool.swift"), file: W08.noteToolSourceLabel)
        let resolution = try SyntacticResolution(sources: [source]).resolve()
        return ScanReport.build(label: "NoteTool", resolution: resolution, dictionaries: try W08.scanDictionaries())
    }

    @Test func theTableIsTheGolden() throws {
        expectTextBytes(try Self.report().tableText, try W08.text("scan/expected-syntactic.table.txt"), "table")
    }

    @Test func theYAMLIsTheGolden() throws {
        expectTextBytes(try Self.report().yamlText, try W08.text("scan/expected-syntactic.yaml"), "yaml")
    }

    @Test func theTwentyOneSymbolsAreAllInGroupQuestionMark() throws {
        let report = try Self.report()
        #expect(report.precision == .syntactic)
        #expect(report.entries.count == 21)
        for entry in report.entries {
            expectScalars(ScanReport.groupLabel(of: entry.symbol), "?")
            #expect(!entry.selectable)
            #expect(entry.symbol.group == nil)
        }
    }

    @Test func theYAMLHasNoSelectableItem() throws {
        let report = try Self.report()
        let loaded = try BibliotekSelection.load(SourceText(text: report.yamlText, file: "scan.yaml"))
        #expect(loaded.isEmpty)
    }

    @Test func theNamespacesAreQuestionMarkOrQuestionMarkDotType() throws {
        let resolution = try SyntacticResolution(
            sources: [
                SourceText(
                    text: try W08.text("scan/NoteTool/Sources/NoteTool/NoteTool.swift"),
                    file: W08.noteToolSourceLabel)
            ]
        ).resolve()
        #expect(resolution.precision == .syntactic)
        for symbol in resolution.symbols {
            let path = symbol.namespace.path
            #expect(path == "?" || path.hasPrefix("?."), "\(path)")
        }
    }
}

@Suite struct W08_1_Words {

    private func missing(_ signature: String) throws -> [String] {
        ScanWords.missingWords(of: try Signature(parsing: signature), lexicon: try W08.lexicon("scan/lexicon"))
    }

    @Test func aLongSignatureListsEveryMissingWordInOrder() throws {
        #expect(
            try missing("split(separator:maxSplits:omittingEmptySubsequences:)")
                == ["split", "separator", "max", "splits", "omitting", "subsequences"])
    }

    @Test func aTypeNameIsSplitIntoItsWords() throws {
        #expect(try missing("JSONEncoder") == ["JSON", "encoder"])
    }

    @Test func anInitializerWithAnUnlabeledArgumentHasNoWords() throws {
        #expect(try missing("init(_:)").isEmpty)
    }

    @Test func theBaseNameOfInitIsNotLookedUp() throws {
        #expect(try missing("init(fileURLWithPath:)") == ["file", "URL", "with", "path"])
    }

    @Test func labelsAreLookedUpAndKnownWordsAreSkipped() throws {
        #expect(try missing("write(to:options:)") == ["write", "options"])
    }

    @Test func theWordsOfAScanYAMLAreReadFromItsWordsLists() throws {
        let words = ScanWords.words(inScanYAML: try W08.text("lexicon/suggest/scan.yaml"))
        #expect(words == ["encode", "file", "with", "string"])
    }

    @Test func theWordsOfTheNoteToolYAMLAreEachListedOnce() throws {
        let words = ScanWords.words(inScanYAML: try W08.text("scan/expected.yaml"))
        #expect(Set(words).count == words.count)
        #expect(words.first == "JSON")
        #expect(words.contains("encode"))
        #expect(words.contains("subsequences"))
    }
}
