// HELD (W09 P7(b), Q9: the manifest records each protocol's parents): move to
// Tests/GikhCoreTests/W09_1_ManifestParents.swift when the API below exists, and add its count (5)
// to scripts/test-counts/. Fixtures: Tests/Fixtures/W09/manifest-refinement.yaml,
// Tests/Fixtures/W09/held/generator/ (Kit.swiftinterface is real swiftc 6.4.2 output of Kit.swift
// beside it).
//
// ASSUMED API (new):
//
//     extension ManifestEntry {
//         /// Type entries of protocols only: the protocols the interface declaration inherits
//         /// from, as type namespaces (`Kit.Command`), in interface order. Empty otherwise.
//         /// Stored; the memberwise `init` gains a last parameter `parents: [Namespace] = []`.
//         public var parents: [Namespace]
//     }
//
// Text (BG §9.1): `, parents: ["Kit.Command", …]` at the end of a type entry's line, written only
// when not empty (so every manifest without refinement, the locked W07 goldens included, is
// unchanged). The reader accepts the key on `kind: type` entries only, as a list of namespaces.
//
// Generator rule: for each selected protocol, each inherited type of its interface declaration
// whose module belongs to a configured group is recorded as `<group namespace>.<name>`; others
// (`Swift::Sendable` when Swift is no group, `AnyObject`) are left out. Non-protocol types record
// none. Whether a parent is itself selected does not matter.

import Testing
import GikhCore

@Suite struct W09_1_ManifestParents {

    @Test func theReaderReadsParents() throws {
        let manifest = try W09.refinementManifest()
        let parents = manifest.entries.filter { !$0.parents.isEmpty }
            .map { "\($0.english.text) <- \($0.parents.map(\.path).joined(separator: ","))" }
        #expect(parents == ["AsyncCommand <- Kit.Command", "Command <- Kit.Arguments"])
    }

    @Test func theWriterWritesTheFixtureByteForByte() throws {
        let text = try W09.refinementManifestText()
        #expect(Array(try W09.refinementManifest().text.utf8) == Array(text.utf8))
        let plain = try W09.text("manifest.yaml")
        #expect(Array(try W09.manifest().text.utf8) == Array(plain.utf8), "no parents: no key")
    }

    @Test func parentsOnlyOnTypeEntriesAndOnlyAsNamespaces() {
        let text = try! W09.text("manifest.yaml")
        let runLine = #"  - {namespace: "Kit.AsyncCommand", english: "run()", yiddish: "לויף()", kind: func, fallback: [requirement]}"#
        let typeLine = #"  - {namespace: "Kit", english: "Plain", yiddish: "״פשוט", kind: type, generic: false}"#
        #expect(text.contains(runLine), "fixture line")
        func load(_ text: String) throws -> BibliotekManifest {
            try BibliotekManifest.load(SourceText(text: text, file: "m.yaml"))
        }
        let onFunc = text.replacingOccurrences(of: runLine, with: String(runLine.dropLast()) + #", parents: ["Kit.Command"]}"#)
        #expect(thrownBibliotekError { try load(onFunc) } != nil, "parents on a func entry")
        let entries = "entries:\n"
        let bad = text.replacingOccurrences(
            of: entries, with: entries + String(typeLine.dropLast()) + #", parents: ["not a namespace!"]}"# + "\n")
        #expect(thrownBibliotekError { try load(bad) } != nil, "a parent that is no namespace")
        let good = text.replacingOccurrences(
            of: entries, with: entries + String(typeLine.dropLast()) + #", parents: ["Kit.Command"]}"# + "\n")
        #expect(thrownBibliotekError { try load(good) } == nil, "the control")
    }

    @Test func theMemberwiseInitializerTakesParents() throws {
        let entry = ManifestEntry(
            namespace: Namespace("Kit"), english: try Signature(parsing: "AsyncCommand"),
            yiddish: try Signature(parsing: "\u{05F4}אסינכראן\u{05BE}באפעל"), kind: .type, generic: false, fallback: [],
            parents: [Namespace("Kit.Command")])
        #expect(entry.parents == [Namespace("Kit.Command")])
    }

    @Test func theGeneratorRecordsTheParentsFromTheInterface() throws {
        func text(_ name: String) throws -> String { try W09.text("held/generator/\(name)") }
        let config = try BibliotekConfig.load(SourceText(text: try text("config.yaml"), file: "config.yaml"))
        let lexicon = try Lexicon.load(
            canonical: SourceText(text: try text("lexicon/canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try text("lexicon/suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try text("lexicon/candidates.yaml"), file: "candidates.yaml"))
        let generation = try BibliotekGenerator.generate(
            interfaces: [
                InterfaceText(
                    module: "Kit",
                    source: SourceText(text: try text("Kit.swiftinterface"), file: "Kit.swiftinterface"))
            ],
            config: config,
            selection: try BibliotekSelection.load(SourceText(text: try text("selection.yaml"), file: "selection.yaml")),
            lexicon: lexicon, sdkVersion: "fixture")
        let types = generation.manifest.entries.filter { $0.kind == .type }
        let parents = types.map { "\($0.english.text) <- [\($0.parents.map(\.path).joined(separator: ","))]" }.sorted()
        #expect(
            parents == [
                "Arguments <- []", "AsyncCommand <- [Kit.Command]", "Command <- [Kit.Arguments]", "Plain <- []",
                "Tool <- []",
            ])
        // The requirements stay requirements; the text carries the parents.
        #expect(generation.manifest.text.contains(#"kind: type, generic: false, parents: ["Kit.Command"]}"#))
    }
}
