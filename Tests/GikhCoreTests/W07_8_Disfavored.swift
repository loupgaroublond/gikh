// Task 0105, D-0057 item 1: every forwarding wrapper is declared `@_disfavoredOverload`, so that a
// call that fits both the original and its wrapper resolves to the original; an original that is
// itself disfavored is not wrapped (reason `unsupported-feature`); type aliases and imports carry no
// such attribute. Fixture: Tests/Fixtures/W07/review/disfavored/ (real `swiftc` 6.4.2 interface of
// `Kit.swift` beside it) and review/lexicon/.
//
// The rule tested: the attribute appears exactly once in the wrapper's block, ON the line that introduces
// the member (`@_disfavoredOverload @_transparent public func …`, `@_disfavoredOverload public var …`;
// the orchestrator's placement decision for task 0105, which keeps every line number of the locked
// expected wrappers), and nowhere else: not on a line of its own, not inside the accessors or body. `@_disfavoredOverload`
// is accepted by Swift 6.4.2 on a `var` and a `subscript` as well as on a function or initializer
// (verified with swiftc -warnings-as-errors); on a property it rarely matters (a Yiddish name is
// never the original's), but D-0057 item 1 names properties, so they carry it too.

import Testing
import GikhCore

@Suite struct W07_8_Disfavored {

    static let directory = "disfavored"

    /// The forwarding wrappers the run must write, by a marker of their declaration line.
    static let forwardingMarkers = [
        "func לאג(ווערט value",  // top-level function
        "func צאל(פון item",  // copied @available and @discardableResult
        "init(_ text: Swift::String, צעטל label",
        "init(ווערט value: Swift::Int = 0)",
        "static func מאך(זאך item",
        "var גרייס:",  // get-only property
        "subscript(שפאלט i",
        "var ווערט:",  // settable property
        "static func אייגן(_ p0",  // enum case with payload
        "static var פארנט:",  // enum case without payload
    ]

    @Test func everyForwardingWrapperCarriesTheAttributeExactlyOnceInItsAttributeList() throws {
        let text = try W07Review.wrapper(try W07Review.generate(Self.directory)).text
        let members = W07Review.declarationBlocks(text).filter { !W07Review.isTypeAliasBlock($0) }
        #expect(members.count == Self.forwardingMarkers.count, "forwarding wrappers: \(members.count)")
        for marker in Self.forwardingMarkers {
            let block = try W07Review.block(containing: marker, in: text)
            let lines = block.split(separator: "\n").map(String.init)
            guard let declaration = W07Review.declarationLineIndex(lines) else {
                Issue.record("no declaration line in the block of \(fp(marker))")
                continue
            }
            let line = lines[declaration]
            let others = lines.indices.filter { $0 != declaration }.map { lines[$0] }.joined(separator: "\n")
            #expect(
                W07Review.count("@_disfavoredOverload ", in: line) == 1,
                "\(fp(marker)): \(W07Review.count("@_disfavoredOverload", in: line)) times on the declaration line")
            #expect(
                W07Review.count("@_disfavoredOverload", in: others) == 0,
                "\(fp(marker)): \(W07Review.count("@_disfavoredOverload", in: others)) times on other lines")
        }
    }

    @Test func copiedAttributesStayBesideTheAddedOne() throws {
        let text = try W07Review.wrapper(try W07Review.generate(Self.directory)).text
        let block = try W07Review.block(containing: "func צאל(פון item", in: text)
        let expected = """
            extension Kit::Box {
                @available(macOS 10.15, *)
                @discardableResult
                @_transparent public func צאל(פון item: Swift::Int) -> Swift::Int {
                    self.count(of: item)
                }
            }
            """
        expectScalars(W07Review.withoutDisfavored(block), expected, "count(of:) without the added attribute")
        #expect(W07Review.count("@_disfavoredOverload", in: block) == 1, "the added attribute, once")
        #expect(
            W07Review.count("    @_disfavoredOverload @_transparent public func צאל(פון item", in: block) == 1,
            "on the declaration line, after the copied attributes")
    }

    @Test func anOriginalThatIsItselfDisfavoredIsNotWrapped() throws {
        let generation = try W07Review.generate(Self.directory)
        let text = try W07Review.wrapper(generation).text
        #expect(W07Review.count("func מאך(ווערט", in: text) == 0, "no wrapper for make(value:)")
        let manifest = generation.manifest
        #expect(
            !manifest.entries.contains { scalars($0.english.text) == scalars("make(value:)") },
            "make(value:) is not an entry")
        let expected = [
            try W07.unwrapped("Kit.Box", "init()", .noRenameNeeded, nil),
            try W07.unwrapped("Kit.Box", "make(value:)", .unsupportedFeature, .unsupported),
        ]
        #expect(manifest.unwrapped.map { fp($0) } == expected.map { fp($0) }, "unwrapped")
    }

    @Test func typeAliasesAndImportsCarryNoSuchAttribute() throws {
        let text = try W07Review.wrapper(try W07Review.generate(Self.directory)).text
        let aliases = W07Review.declarationBlocks(text).filter(W07Review.isTypeAliasBlock)
        #expect(aliases.count == 2, "type aliases: \(aliases.count)")
        for block in aliases + W07Review.headerBlocks(text) {
            #expect(W07Review.count("_disfavoredOverload", in: block) == 0, "\(fp(block))")
        }
        let generation = try W07Review.generate(Self.directory)
        #expect(W07Review.count("_disfavoredOverload", in: generation.files[1].text) == 0, "umbrella")
    }
}
