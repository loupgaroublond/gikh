// Task 0105, D-0057 item 1 as replaced by D-0061 item 2 (task 0108, lock change): a forwarding wrapper is
// declared `@_disfavoredOverload` exactly when its original is, or when an English call could reach it (an
// initializer or subscript that can be called without writing a Yiddish label), so that a call that fits both
// the original and its wrapper resolves to the original; an original that is disfavored AND reachable without
// a Yiddish label is not wrapped (reason `unsupported-feature`), any other disfavored original is; type
// aliases and imports carry no such attribute. Fixture: Tests/Fixtures/W07/review/disfavored/ (real `swiftc`
// 6.4.2 interface of `Kit.swift` beside it) and review/lexicon/. The full case table is W07_9_Mirror.
//
// The rule tested: where present, the attribute appears exactly once in the wrapper's block, ON the line that
// introduces the member (`@_disfavoredOverload @_transparent public func …`, `@_disfavoredOverload public var
// …`; D-0059 item 1), and nowhere else: not on a line of its own, not inside the accessors or body; where
// absent, it appears nowhere in the block.

import Testing
import GikhCore

@Suite struct W07_8_Disfavored {

    static let directory = "disfavored"

    /// The forwarding wrappers the run must write, by a marker of their declaration line, and whether each
    /// carries the attribute (D-0061 item 2).
    static let forwardingMarkers: [(String, Bool)] = [
        ("func לאג(ווערט value", false),  // top-level function: a Yiddish base name
        ("func צאל(פון item", false),  // copied @available and @discardableResult; a Yiddish base name
        ("init(_ text: Swift::String, צעטל label", true),  // reachable: `Box("a")` (the labelled one has a default)
        ("init(ווערט value: Swift::Int = 0)", true),  // reachable: `Box()`
        ("static func מאך(זאך item", false),
        ("var גרייס:", false),  // get-only property
        ("subscript(שפאלט i", false),  // needs its Yiddish label
        ("var ווערט:", false),  // settable property
        ("static func אייגן(_ p0", false),  // enum case with payload
        ("static var פארנט:", false),  // enum case without payload
        ("func מאך(ווערט value", true),  // the original is disfavored and needs a label: wrapped, disfavored
    ]

    @Test func everyForwardingWrapperCarriesTheAttributeExactlyOnceInItsAttributeList() throws {
        let text = try W07Review.wrapper(try W07Review.generate(Self.directory)).text
        let members = W07Review.declarationBlocks(text).filter { !W07Review.isTypeAliasBlock($0) }
        #expect(members.count == Self.forwardingMarkers.count, "forwarding wrappers: \(members.count)")
        for (marker, disfavored) in Self.forwardingMarkers {
            let block = try W07Review.block(containing: marker, in: text)
            let lines = block.split(separator: "\n").map(String.init)
            guard let declaration = W07Review.declarationLineIndex(lines) else {
                Issue.record("no declaration line in the block of \(fp(marker))")
                continue
            }
            let line = lines[declaration]
            let others = lines.indices.filter { $0 != declaration }.map { lines[$0] }.joined(separator: "\n")
            #expect(
                W07Review.count("@_disfavoredOverload ", in: line) == (disfavored ? 1 : 0)
                    && (!disfavored || line.trimmingCharacters(in: .whitespaces).hasPrefix("@_disfavoredOverload ")),
                "\(fp(marker)): \(W07Review.count("@_disfavoredOverload", in: line)) times on the declaration line, expected \(disfavored ? 1 : 0)")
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
        expectScalars(block, expected, "count(of:): the copied attributes and no @_disfavoredOverload (a Yiddish base name)")
        #expect(W07Review.count("@_disfavoredOverload", in: block) == 0, "no added attribute")
    }

    @Test func aDisfavoredOriginalThatNeedsAYiddishNameIsWrappedDisfavored() throws {
        let generation = try W07Review.generate(Self.directory)
        let text = try W07Review.wrapper(generation).text
        let expected = """
            extension Kit::Box {
                @_disfavoredOverload @_transparent public func מאך(ווערט value: Swift::Int) -> Swift::Int {
                    self.make(value: value)
                }
            }
            """
        #expect(
            W07Review.declarationBlocks(text).filter { scalars($0) == scalars(expected) }.count == 1,
            "the wrapper of make(value:), disfavored like its original")
        let manifest = generation.manifest
        #expect(
            manifest.entries.filter { scalars($0.english.text) == scalars("make(value:)") }.map { fp($0.yiddish) }
                == [fp(try W07.sig("מאך(ווערט:)"))],
            "make(value:) is an entry")
        let unwrapped = [try W07.unwrapped("Kit.Box", "init()", .noRenameNeeded, nil)]
        #expect(manifest.unwrapped.map { fp($0) } == unwrapped.map { fp($0) }, "unwrapped")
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
