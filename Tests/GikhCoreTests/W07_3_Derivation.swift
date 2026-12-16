// W07.3: dictionary 2 derived from the ביבליאטעק sources equals the manifest's dictionary entries.
// Plan: docs/w07-test-plan.md section 5.1. Fixtures: Tests/Fixtures/W07/expected/, forms-bad.swift,
// lexicon/ (for the collision).

import Testing
import GikhCore

@Suite struct W07_3_Derivation {

    static func expectedSources() throws -> [SourceText] {
        [
            SourceText(text: try W07.expectedWrapper(), file: W07.wrapperPath),
            SourceText(text: try W07.expectedUmbrella(), file: W07.umbrellaPath),
        ]
    }

    /// Lines in the wrapper of the module entry and the 18 manifest entries, in order.
    static let expectedLines = [4, 7, 9, 11, 13, 15, 20, 24, 31, 37, 43, 49, 63, 77, 85, 91, 97, 105, 113]

    @Test func derivationFromTheExpectedSourcesEqualsTheManifest() throws {
        let derived = try BibliotekDictionary.derive(from: try Self.expectedSources(), config: try W07.config())
        #expect(derived.count == 19, "entry count")
        #expect(derived.allSatisfy { $0.dictionary == .bibliotek }, "all dictionary 2")
        let fromManifest = try W07.expectedManifest().dictionaryEntries
        #expect(derived.map { W07.triple($0) } == fromManifest.map { W07.triple($0) }, "triples vs manifest")
        #expect(derived.map { W07.triple($0) } == (try W07.expectedTriples()), "triples vs plan")
        let locations = Self.expectedLines.map { fp(Loc(file: W07.wrapperPath, line: $0)) }
        #expect(derived.map { fp($0.location) } == locations, "locations")
    }

    // Amendment 1, plan section 3.1: the pile/ expected files. The plan gives the member lines as
    // 11 and 17 (the `extension` lines); BG section 9.4 and the Kit test above use the member's
    // own line, so the members are expected at 12 and 18 (see the test report).
    @Test func derivationFromThePileExpectedSourcesEqualsThePileManifest() throws {
        let sources = [
            SourceText(text: try W07.pileExpectedWrapper(), file: W07.pileWrapperPath),
            SourceText(text: try W07.pileExpectedUmbrella(), file: W07.umbrellaPath),
        ]
        let derived = try BibliotekDictionary.derive(from: sources, config: try W07.pileConfig())
        let manifest = try BibliotekManifest.load(
            SourceText(text: try W07.pileExpectedManifestText(), file: "manifest.yaml"))
        let expected = [
            try W07.triple("#module", "Pile", "\u{05F4}הויפן"),
            try W07.triple("Pile", "Queue", "\u{05F4}שלאנג"),
            try W07.triple("Pile", "Stack", "\u{05F4}שטאפל"),
            try W07.triple("Pile.Queue", "top()", "שפיץ()"),
            try W07.triple("Pile.Stack", "top()", "שפיץ()"),
        ]
        #expect(derived.map { W07.triple($0) } == expected, "derived triples")
        #expect(manifest.dictionaryEntries.map { W07.triple($0) } == expected, "manifest triples")
        #expect(derived.allSatisfy { $0.dictionary == .bibliotek }, "all dictionary 2")
        let locations = [4, 7, 9, 12, 18].map { fp(Loc(file: W07.pileWrapperPath, line: $0)) }
        #expect(derived.map { fp($0.location) } == locations, "locations")
        #expect(thrownError { try NameMap(entries: derived) } == nil, "strict map")
    }

    @Test func theManifestsDictionaryEntriesAreTheNineteenTriplesWithoutLocations() throws {
        let entries = try W07.expectedManifest().dictionaryEntries
        #expect(entries.map { W07.triple($0) } == (try W07.expectedTriples()))
        #expect(entries.allSatisfy { $0.location == nil }, "locations are nil")
        #expect(entries.allSatisfy { $0.dictionary == .bibliotek }, "all dictionary 2")
    }

    @Test func theDerivedEntriesFormAStrictMap() throws {
        let derived = try BibliotekDictionary.derive(from: try Self.expectedSources(), config: try W07.config())
        let map = try NameMap(entries: derived)
        expectScalars(
            map.yiddish(for: try W07.sig("count(of:)"), in: Namespace("Kit.Box"))?.text ?? "nil", "צאל(פון:)",
            "count(of:)")
        expectScalars(
            map.english(for: try W07.sig("(ווערט:)"), in: Namespace("Kit.Box"))?.text ?? "nil", "init(value:)",
            "(ווערט:)")
        expectScalars(
            map.english(for: try W07.sig("\u{05F4}קיט"), in: BibliotekDictionary.moduleNamespace)?.text ?? "nil",
            "Kit", "module ״קיט")
    }

    @Test func overloadsOfOneSignatureMergeIntoOneEntry() throws {
        let text = """
            import Kit
            extension Kit::Box {
                @_transparent public func צאל(פון item: Swift::Int) -> Swift::Int { self.count(of: item) }
                @_transparent public func צאל(פון item: Swift::Double) -> Swift::Int { self.count(of: item) }
            }

            """
        let derived = try BibliotekDictionary.derive(
            from: [SourceText(text: text, file: "\u{05F4}קיט/a.swift")], config: try W07.config())
        #expect(derived.map { W07.triple($0) } == [try W07.triple("Kit.Box", "count(of:)", "צאל(פון:)")])
    }

    @Test func oneYiddishSignatureForTwoEnglishOnesIsLeftToTheStrictMap() throws {
        let text = """
            import Kit
            extension Kit::Box {
                @_transparent public func צאל(פון item: Swift::Int) -> Swift::Int { self.count(of: item) }
                @_transparent public mutating func צאל(פון value: Value) { self.reset(to: value) }
            }

            """
        let derived = try BibliotekDictionary.derive(
            from: [SourceText(text: text, file: "\u{05F4}קיט/a.swift")], config: try W07.config())
        let error = thrownError { try NameMap(entries: derived) }
        guard case .duplicateYiddishName(let namespace, _, _) = error else {
            Issue.record("expected duplicateYiddishName, got \(error.map { fp($0) } ?? "no error")")
            return
        }
        expectScalars(namespace.path, "Kit.Box", "namespace")
    }

    @Test func twoYiddishSignaturesForOneEnglishOneFailDerivation() throws {
        let text = """
            import Kit
            extension Kit::Box {
                @_transparent public func צאל(פון item: Swift::Int) -> Swift::Int { self.count(of: item) }
                @_transparent public func זאך(פון item: Swift::Int) -> Swift::Int { self.count(of: item) }
            }

            """
        expectBibliotekError(
            .twoYiddishNames(
                namespace: Namespace("Kit.Box"), english: try W07.sig("count(of:)"),
                first: try W07.sig("צאל(פון:)"), second: try W07.sig("זאך(פון:)"))
        ) {
            try BibliotekDictionary.derive(
                from: [SourceText(text: text, file: "\u{05F4}קיט/a.swift")], config: try W07.config())
        }
    }

    @Test func aFileThatIsNotAWrapperFailsAtItsFirstBadDeclaration() throws {
        let label = "\u{05F4}קיט/forms-bad.swift"
        let source = SourceText(text: try W07.text("forms-bad.swift"), file: label)
        let error = thrownBibliotekError {
            try BibliotekDictionary.derive(from: [source], config: try W07.config())
        }
        guard case .notAWrapperForm(let location, _) = error else {
            Issue.record("expected notAWrapperForm, got \(error.map { fp($0) } ?? "no error")")
            return
        }
        #expect(fp(location) == fp(Loc(file: label, line: 4)), "location \(fp(location))")
    }

    @Test func aCollisionInGenerationFailsAndWritesNothing() throws {
        let suggested = try W07.replacingLine(
            "  - {yiddish: הינטן, english: trailing, note: placeholder}",
            with: ["  - {yiddish: פארנט, english: trailing, note: placeholder}"],
            in: try W07.lexiconText("suggested.yaml"))
        let lexicon = try W07.lexicon(suggested: suggested)
        expectBibliotekError(
            .collision(
                namespace: Namespace("Kit.Side"), yiddish: try W07.sig("פארנט"), first: try W07.sig("leading"),
                second: try W07.sig("trailing"))
        ) { try W07.generate(lexicon: lexicon) }
    }
}
