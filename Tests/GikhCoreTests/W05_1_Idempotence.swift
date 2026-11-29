// W05.1: `gikh fmt` is idempotent on the whole corpus; fmt output is a fixed point.
// Plan: docs/w05-test-plan.md section 2. Fixtures: Tests/Fixtures/W05/{fmt,w04-corpus,showcase},
// the W04 corpus inputs and the W03 `.gikh` fixtures (read from their locked files). Every
// comparison is byte for byte; nothing is removed from either side.

import Testing
import GikhCore

@Suite struct W05_1_Idempotence {

    @Test func theCorpusHasEveryFixture() {
        #expect(W05.w03GikhFiles.count == 27, "W03 .gikh fixtures found: \(W05.w03GikhFiles)")
        #expect(W05.expectedFiles.count == 27)
        #expect(W05.idempotenceCorpus.count == 20 + 1 + 27 + 6 + 27)
    }

    @Test(arguments: W05.idempotenceCorpus)
    func formattingTwiceGivesTheBytesOfFormattingOnce(path: String) throws {
        let x = try W05.decoded(path)
        let s5 = try W05.spellings()
        let once = try W05.fmt(x, spellings: s5)
        let twice = try W05.fmt(once, spellings: s5)
        expectBytes(twice, once, "\(path): fmt(fmt(x)) against fmt(x)")
    }

    @Test(arguments: W05.expectedFiles)
    func fmtOutputIsAFixedPointWithNoChanges(file: String) throws {
        let y = try W05.fixture(file)
        let result = try ModeBFormatter.format(y, spellings: try W05.spellings())
        expectBytes(result.text, y, "\(file): fmt(y) against y")
        #expect(result.changes.isEmpty, "\(file): changes \(result.changes.map { fp($0) })")
    }
}
