// W08.1: the index dump text format (TL §3.2.3) reads and writes the occurrences of an index.
// Plan: docs/w08-test-plan.md section 2.1. Fixtures: Tests/Fixtures/W08/scan.

import Foundation
import Testing
import GikhCore

@Suite struct W08_1_IndexDump {

    @Test func theNoteToolDumpHasFiftyTwoOccurrences() throws {
        let occurrences = try W08.noteToolOccurrences()
        #expect(occurrences.count == 52)
    }

    @Test func theOccurrenceAtLine15Column35IsTheClassPropertyDefault() throws {
        let occurrences = try W08.noteToolOccurrences()
        // Two occurrences share the position: the accessor `getter:default` and the property.
        let found = occurrences.filter { $0.line == 15 && $0.column == 35 && $0.name == "default" }
        try #require(found.count == 1)
        let occurrence = found[0]
        expectScalars(occurrence.name, "default")
        expectScalars(occurrence.usr, "c:objc(cs)NSFileManager(cpy)defaultManager")
        expectScalars(occurrence.module, "NoteTool")
        expectScalars(occurrence.file, "Sources/NoteTool/NoteTool.swift")
        #expect(occurrence.kind == 20)
        #expect(occurrence.subkind == 0)
        #expect(occurrence.roles.rawValue == 65548)
        #expect(occurrence.roles.contains(.reference))
        #expect(!occurrence.roles.contains(.implicit))
        #expect(
            occurrence.relations == [IndexRelation(roles: IndexRoles(rawValue: 65536), usr: "s:8NoteToolAAV4mainyyKFZ")])
    }

    @Test func theAccessorOccurrenceAtTheSamePositionIsKept() throws {
        let occurrences = try W08.noteToolOccurrences()
        let accessor = occurrences.filter { $0.line == 15 && $0.column == 35 && $0.name == "getter:default" }
        #expect(accessor.count == 1)
        #expect(accessor.first?.kind == 17)
        #expect(accessor.first?.subkind == 3)
    }

    @Test(arguments: ["scan/index-dump.tsv", "audit/index-dump.tsv"])
    func theTextOfTheParsedOccurrencesIsTheFileByteForByte(_ path: String) throws {
        let original = try W08.text(path)
        let occurrences = try IndexDump.parse(original)
        expectTextBytes(IndexDump.text(of: occurrences), original, path)
    }

    @Test func theHeaderIsTheFirstLine() {
        expectScalars(IndexDump.header, "# index-dump 1")
        expectTextBytes(IndexDump.text(of: []), "# index-dump 1\n")
    }

    @Test func anEmptyLastLineIsAllowed() throws {
        let occurrences = try IndexDump.parse("# index-dump 1\n")
        #expect(occurrences.isEmpty)
    }

    // MARK: Malformed input

    private func firstLine() throws -> String {
        let text = try W08.text("scan/index-dump.tsv")
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
        return String(lines[1])
    }

    /// The line number of the `.malformedIndexDump` error `text` produces, or nil.
    private func malformedLine(_ text: String) -> Int? {
        do throws(ToolingError) {
            _ = try IndexDump.parse(text)
            return nil
        } catch {
            if case .malformedIndexDump(let line, _) = error { return line }
            return nil
        }
    }

    @Test func aLineWithNineFieldsIsMalformed() throws {
        let valid = try firstLine()
        var fields = valid.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        try #require(fields.count == 10)
        fields.removeLast()
        let text = "# index-dump 1\n" + fields.joined(separator: "\t") + "\n"
        #expect(malformedLine(text) == 2)
    }

    @Test func aLineWithElevenFieldsIsMalformed() throws {
        let text = "# index-dump 1\n" + (try firstLine()) + "\textra\n"
        #expect(malformedLine(text) == 2)
    }

    @Test func aHeaderOtherThanTheDumpHeaderIsMalformed() throws {
        let text = "# index-dump 2\n" + (try firstLine()) + "\n"
        #expect(malformedLine(text) == 1)
        #expect(malformedLine((try firstLine()) + "\n") == 1)
    }

    @Test func aNonIntegerFieldIsMalformedAtItsLine() throws {
        let valid = try firstLine()
        var fields = valid.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        try #require(fields.count == 10)
        fields[2] = "fifteen"
        let bad = fields.joined(separator: "\t")
        // Two good lines, then the bad one: the error names line 4.
        let text = "# index-dump 1\n" + valid + "\n" + valid + "\n" + bad + "\n"
        #expect(malformedLine(text) == 4)
    }

    @Test func aNonIntegerRolesFieldIsMalformed() throws {
        let valid = try firstLine()
        var fields = valid.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        fields[4] = "0x10"
        let text = "# index-dump 1\n" + fields.joined(separator: "\t") + "\n"
        #expect(malformedLine(text) == 2)
    }
}
