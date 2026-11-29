// Task 0105, D-0057 item 4: a type that code names through a protocol's member type alias is wrapped
// where a type alias can express it. The real cases are SwiftUI's
// `FileDocument.ReadConfiguration = SwiftUI.FileDocumentReadConfiguration`,
// `FileDocument.WriteConfiguration` and `NSViewRepresentable.Context =
// SwiftUI.NSViewRepresentableContext<Self>` (the SDK 27.2 SwiftUI interface, a `typealias` without
// modifiers in the protocol body). Each can be expressed: `extension M::P { public typealias Y =
// Self.E }` compiles and a conforming type can write `Y` in a requirement's signature (verified with
// swiftc 6.4.2 for a plain alias, a `Self`-generic alias and an alias of an associated type). So the
// expected behaviour is: a protocol-body type alias is counted (kind `type`, namespace the protocol,
// no fallback context: it is not a requirement, a conformer never declares it) and wrapped in that
// form, like an associated type (BG §7.3), which keeps its `requirement` context.
// Fixture: Tests/Fixtures/W07/review/aliases/ (real swiftc output of Kit.swift beside it).

import Testing
import GikhCore

@Suite struct W07_8_ProtocolAliases {

    static func alias(_ yiddish: String, _ english: String) -> String {
        "extension Kit::Document {\n    public typealias \(yiddish) = Self.\(english)\n}"
    }

    @Test func protocolMemberAliasesAreWrappedAsTypeAliasesOnSelf() throws {
        let text = try W07Review.wrapper(try W07Review.generate("aliases")).text
        let expected = [
            ("ReadConfiguration", Self.alias("\u{05F4}לייען\u{05BE}קאנפיגוראציע", "ReadConfiguration")),
            ("Context", Self.alias("\u{05F4}קאנטעקסט", "Context")),
            ("Item", Self.alias("\u{05F4}זאך", "Item")),
            ("Snapshot", Self.alias("\u{05F4}בילד", "Snapshot")),
        ]
        for (english, block) in expected {
            let hits = W07Review.declarationBlocks(text).filter { scalars($0) == scalars(block) }
            #expect(hits.count == 1, "\(english): expected the block \(fp(block))")
        }
        #expect(W07Review.declarationBlocks(text).count == 5, "the protocol's own alias and four member aliases")
    }

    @Test func theManifestHasTheAliasesAsTypeEntries() throws {
        let manifest = try W07Review.generate("aliases").manifest
        let expected = [
            ManifestEntry(namespace: Namespace("Kit"), english: try W07.sig("Document"),
                          yiddish: try W07.sig("\u{05F4}דאקומענט"), kind: .type, generic: false, fallback: []),
            ManifestEntry(namespace: Namespace("Kit.Document"), english: try W07.sig("Context"),
                          yiddish: try W07.sig("\u{05F4}קאנטעקסט"), kind: .type, generic: false, fallback: []),
            ManifestEntry(namespace: Namespace("Kit.Document"), english: try W07.sig("Item"),
                          yiddish: try W07.sig("\u{05F4}זאך"), kind: .type, generic: false, fallback: []),
            ManifestEntry(namespace: Namespace("Kit.Document"), english: try W07.sig("ReadConfiguration"),
                          yiddish: try W07.sig("\u{05F4}לייען\u{05BE}קאנפיגוראציע"), kind: .type, generic: false,
                          fallback: []),
            ManifestEntry(namespace: Namespace("Kit.Document"), english: try W07.sig("Snapshot"),
                          yiddish: try W07.sig("\u{05F4}בילד"), kind: .type, generic: false, fallback: [.requirement]),
        ]
        #expect(manifest.entries.map { fp($0) } == expected.map { fp($0) })
        #expect(manifest.unwrapped.map { fp($0) } == [])
    }

    /// Guard: an associated type alone (selected without the aliases) is wrapped today.
    @Test func anAssociatedTypeIsWrappedOnSelf() throws {
        let selection = """
            format: 1
            symbols:
              - {namespace: Kit, english: Document}
              - {namespace: Kit.Document, english: Snapshot}

            """
        let text = try W07Review.wrapper(try W07Review.generate("aliases", selection: selection)).text
        let block = Self.alias("\u{05F4}בילד", "Snapshot")
        #expect(W07Review.declarationBlocks(text).filter { scalars($0) == scalars(block) }.count == 1, "\(fp(text))")
    }
}
