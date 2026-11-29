// W07.1 (generation): the standard run writes exactly the expected wrapper, umbrella and
// manifest, deterministically and whatever the selection's order.
// Plan: docs/w07-test-plan.md sections 0.5 and 3.1 ("Generation"). Fixtures: Tests/Fixtures/W07/
// Kit.swiftinterface, config.yaml, selection.yaml, lexicon/, expected/.

import Testing
import GikhCore

@Suite struct W07_1_Generate {

    @Test func theStandardRunWritesTheExpectedWrapperAndUmbrellaByteForByte() throws {
        let generation = try W07.generate()
        #expect(generation.files.count == 2, "file count: \(generation.files.map { fp($0) })")
        guard generation.files.count == 2 else { return }
        expectScalars(generation.files[0].path, W07.wrapperPath, "files[0].path")
        expectW07Bytes(generation.files[0].text, try W07.expectedWrapper(), "wrapper ״קיט")
        expectScalars(generation.files[1].path, W07.umbrellaPath, "files[1].path")
        expectW07Bytes(generation.files[1].text, try W07.expectedUmbrella(), "umbrella ביבליאטעק")
    }

    @Test func theStandardRunsManifestIsTheExpectedManifestByteForByte() throws {
        let generation = try W07.generate()
        expectW07Bytes(generation.manifest.text, try W07.expectedManifestText(), "manifest")
    }

    @Test func twoRunsGiveIdenticalOutput() throws {
        let first = try W07.generate()
        let second = try W07.generate()
        Self.expectSameOutput(first, second, "second run")
    }

    @Test func theSelectionsOrderDoesNotChangeTheOutput() throws {
        let standard = try W07.generate()
        let reversed = try W07.generate(selection: Array(try W07.selection().reversed()))
        Self.expectSameOutput(reversed, standard, "reversed selection")
    }

    // MARK: Members of an underscored, internal protocol (amendment 1)

    @Test func thePileRunWritesTheExpectedFilesAndManifestByteForByte() throws {
        let generation = try W07.generatePile()
        #expect(generation.files.count == 2, "file count: \(generation.files.map { fp($0) })")
        if generation.files.count == 2 {
            expectScalars(generation.files[0].path, W07.pileWrapperPath, "files[0].path")
            expectW07Bytes(generation.files[0].text, try W07.pileExpectedWrapper(), "wrapper ״הויפן")
            expectScalars(generation.files[1].path, W07.umbrellaPath, "files[1].path")
            expectW07Bytes(generation.files[1].text, try W07.pileExpectedUmbrella(), "umbrella ביבליאטעק")
        }
        expectW07Bytes(generation.manifest.text, try W07.pileExpectedManifestText(), "pile manifest")
    }

    static func expectSameOutput(
        _ a: BibliotekGeneration, _ b: BibliotekGeneration, _ context: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        #expect(a.files.count == b.files.count, "\(context): file count", sourceLocation: sourceLocation)
        for (x, y) in zip(a.files, b.files) {
            expectScalars(x.path, y.path, "\(context): path", sourceLocation: sourceLocation)
            expectW07Bytes(x.text, y.text, "\(context): \(fp(x.path))", sourceLocation: sourceLocation)
        }
        expectW07Bytes(a.manifest.text, b.manifest.text, "\(context): manifest", sourceLocation: sourceLocation)
    }
}
