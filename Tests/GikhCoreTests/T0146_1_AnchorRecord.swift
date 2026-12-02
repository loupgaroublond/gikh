// Tasks 0146 and 0155 (D-0120), the generator and the record. The wrapper of an original that is emitted into
// the client (`@_alwaysEmitIntoClient`, `@export(implementation)`) AND returns an opaque type AND whose body in
// the interface has an availability condition (`#available`, `#unavailable`) keeps the BG §7.3 form
// (`@_transparent`), and the manifest gains one row for it in a section `anchors:`, written only when there is
// such an original (after `typeCorrections`, the last section):
//
//   anchors:
//     - {group: "<the group's English name>", namespace: "<as in entries>", english: "<as in entries>",
//        declaration: ["<line>", "<line>", ...]}
//
// in the order of `entries`. `declaration` is the anchor's Swift text line by line: the wrapper's block with
// the reserved name `_gikh_anchor_<n>` (n: the row's index from 0), the original's own argument labels, no
// default values, no `@_transparent`, no access modifier (internal; `private` does not work). No line holds
// `"` or `\`. In-process, no subprocess. Fixture: Tests/Fixtures/T0146/ (see T0146Support).
//
// A wrong implementation could still pass: one that detects the availability condition by the text `#available`
// only (an `if #unavailable`, or a condition hidden in a called `@inlinable` helper, is not in the fixture; the
// `nm` cross-check in T0146_2 catches a missed original of the real library).

import Foundation
import Testing
import GikhCore

@Suite struct T0146_1_AnchorRecord {

    static let transparentMark = """
        extension Kit::Shape {
            @_transparent public func צייכן(_ value: Swift::Int) -> some Kit::Shape {
                self.mark(value)
            }
        }
        """

    static let transparentTag = """
        extension Kit::Shape {
            @_transparent public func עטיקעט(_ value: Swift::Int, צווייפל twice: Swift::Bool = false) -> some Kit::Shape {
                self.tag(value, twice: twice)
            }
        }
        """

    // Control (passes before the change): D-0120 keeps every wrapper transparent.
    @Test func theWrappersOfTheAffectedOriginalsStayTransparent() throws {
        let wrapper = try T0146.wrapper()
        #expect(T0146.blocks(of: wrapper, containing: "func צייכן(") == [Self.transparentMark])
        #expect(T0146.blocks(of: wrapper, containing: "func עטיקעט(") == [Self.transparentTag])
        #expect(!wrapper.contains("@inline(never)"), "no wrapper is @inline(never) (the rejected fix)")
        #expect(!wrapper.contains("_gikh_anchor"), "anchors are not part of the library")
    }

    // Control.
    @Test func everyOtherWrapperStaysTransparent() throws {
        let wrapper = try T0146.wrapper()
        let expected = [
            ("func פשוט(", "    @_transparent public func פשוט(_ value: Swift::Int) -> some Kit::Shape {\n        self.plain(value)"),
            ("func ארויסגעפירט(", "    @_transparent public func ארויסגעפירט(_ value: Swift::Int) -> some Kit::Shape {\n        self.exported(value)"),
            ("func צאל(", "    @_transparent public func צאל() -> Swift::Int {\n        self.count()"),
        ]
        for (marker, text) in expected {
            let blocks = T0146.blocks(of: wrapper, containing: marker)
            #expect(blocks.count == 1 && blocks[0].contains(text), "\(marker): \(blocks)")
        }
    }

    // Control.
    @Test func theFormCheckAcceptsTheGeneratedFile() throws {
        let violations = BibliotekFormCheck.violations(in: SourceText(text: try T0146.wrapper(), file: T0146.wrapperPath))
        #expect(violations.isEmpty, "violations: \(violations)")
    }

    // Control.
    @Test func theDerivedDictionaryKeepsAllFiveWrappers() throws {
        let entries = try BibliotekDictionary.derive(
            from: [SourceText(text: try T0146.wrapper(), file: T0146.wrapperPath)], config: try T0146.config())
        let english = Set(entries.map { $0.english.description })
        for name in ["mark(_:)", "tag(_:twice:)", "plain(_:)", "exported(_:)", "count()"] {
            #expect(english.contains(name), "the dictionary derived from the library lacks \(name): \(english.sorted())")
        }
    }

    /// The generator's manifest for the fixture is expected/kit-manifest.yaml, byte for byte: the two affected
    /// originals (`mark(_:)`, `@_alwaysEmitIntoClient`; `tag(_:twice:)`, `@export(implementation)`) have a row
    /// under `anchors:`; the three controls (one underlying type; exported; no opaque result) have none.
    @Test func theManifestRecordsTheTwoAffectedOriginalsAndNotTheControls() throws {
        let manifest = try T0146.generate().manifest.text
        let expected = try T0146.text("expected/kit-manifest.yaml")
        #expect(T0146.anchorsSection(of: manifest) == T0146.anchorsSection(of: expected), "anchors of the generated manifest:\n\(T0146.anchorsSection(of: manifest))")
        #expect(manifest == expected)
        #expect(try T0146.generate().manifest.text == manifest, "the generator is deterministic")
        #expect(T0146.anchorsSection(of: expected).split(separator: "\n").count == 3, "the fixture pins two rows")
    }

    /// A manifest with the section loads and renders the same text (the compiled manifest is read this way).
    @Test func aManifestWithAnchorsRoundTrips() throws {
        let expected = try T0146.text("expected/kit-manifest.yaml")
        let loaded = try BibliotekManifest.load(SourceText(text: expected, file: "kit-manifest.yaml"))
        #expect(loaded.text == expected)
    }

    /// A manifest without affected originals has no `anchors` key at all (so no other golden changes).
    @Test func aManifestWithoutAffectedOriginalsHasNoAnchorsKey() throws {
        var selection = try T0146.text("selection.yaml")
        for affected in ["  - {namespace: Kit.Shape, english: \"mark(_:)\"}\n", "  - {namespace: Kit.Shape, english: \"tag(_:twice:)\"}\n"] {
            #expect(selection.contains(affected))
            selection = selection.replacingOccurrences(of: affected, with: "")
        }
        let generation = try BibliotekGenerator.generate(
            interfaces: [InterfaceText(module: "Kit", source: SourceText(text: try T0146.text("Kit.swiftinterface"), file: "Kit.swiftinterface"))],
            config: try T0146.config(),
            selection: try BibliotekSelection.load(SourceText(text: selection, file: "selection.yaml")),
            lexicon: try Lexicon.load(
                canonical: SourceText(text: try T0146.text("lexicon/canonical.yaml"), file: "canonical.yaml"),
                suggested: SourceText(text: try T0146.text("lexicon/suggested.yaml"), file: "suggested.yaml"),
                candidates: SourceText(text: try T0146.text("lexicon/candidates.yaml"), file: "candidates.yaml")),
            sdkVersion: "fixture")
        #expect(!generation.manifest.text.contains("anchors"), "\(generation.manifest.text)")
        #expect(generation.manifest.text.contains("english: \"plain(_:)\""))
    }

    /// The real library: bibliotek/manifest.yaml ends with exactly the two rows of expected/real-manifest-anchors.yaml
    /// (SwiftUI's `tag(_:includeOptional:)` and `task(name:priority:file:line:_:)`), and the manifest compiled
    /// into the tool is that file. When the selection or the SDK adds an affected original, this golden changes
    /// by a reviewed lock change; T0146_2's `nm` cross-check says whether the list is complete.
    @Test func theRealManifestRecordsTagAndTask() throws {
        let file = String(decoding: try Data(contentsOf: T0146.root.appending(path: "bibliotek/manifest.yaml")), as: UTF8.self)
        let expected = try T0146.text("expected/real-manifest-anchors.yaml")
        #expect(T0146.anchorsSection(of: file) == expected, "anchors of bibliotek/manifest.yaml:\n\(T0146.anchorsSection(of: file))")
        #expect(T0146.anchorsSection(of: CompiledBibliotek.manifest.text) == expected, "the compiled manifest")
    }
}
