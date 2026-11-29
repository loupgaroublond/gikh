// Task 0105, D-0057 item 2: a member that two interfaces of one module declare is one symbol also
// when the two differ only in an ownership word on a parameter (`__shared`, `__owned`, `borrowing`,
// `consuming`): the generator writes ONE wrapper for it; a member that differs in a real way (another
// parameter type) still gets two. Deriving dictionary 2 refuses a repeated declaration.
// Fixture: Tests/Fixtures/W07/review/ownership/ (Kit.swiftinterface: real swiftc output of Kit.swift;
// Kit-second.swiftinterface: the same members without the ownership words, as a module's Clang part
// adds them, and other(_:) with Double).
//
// Assumed error for a repeated declaration (no new BibliotekError case: W07Support.swift's locked
// `fp(_: BibliotekError)` switches exhaustively): `.notAWrapperForm(<location of the repeat>,
// description: <not asserted>)`, the location being the second declaration's first line (its first
// attribute), as for every other derivation location (BG §9.4).

import Testing
import GikhCore

@Suite struct W07_8_Ownership {

    static let directory = "ownership"

    @Test(arguments: [
        ("init(נאמען name", "__shared"), ("func לייג(_ value", "__owned"), ("func נעם(_ value", "borrowing"),
        ("func גיב(_ value", "consuming"),
    ])
    func aMemberDifferingOnlyInAnOwnershipWordIsWrappedOnce(_ marker: String, _ word: String) throws {
        let text = try W07Review.wrapper(try W07Review.generate(Self.directory)).text
        let blocks = W07Review.declarationBlocks(text).filter { W07Review.count(marker, in: $0) > 0 }
        #expect(blocks.count == 1, "\(word): \(blocks.count) wrappers for \(fp(marker))")
    }

    @Test func aMemberDifferingInItsParameterTypeStillGetsTwoWrappers() throws {
        let text = try W07Review.wrapper(try W07Review.generate(Self.directory)).text
        let blocks = W07Review.declarationBlocks(text).filter { W07Review.count("func אנדער(_ value", in: $0) > 0 }
        #expect(blocks.count == 2, "other(_:) wrappers: \(blocks.count)")
        #expect(blocks.filter { W07Review.count("Swift::Int", in: $0) > 0 }.count == 1, "the Int overload")
        #expect(blocks.filter { W07Review.count("Swift::Double", in: $0) > 0 }.count == 1, "the Double overload")
    }

    @Test func theManifestHasOneEntryPerSelectedSymbol() throws {
        let manifest = try W07Review.generate(Self.directory).manifest
        #expect(manifest.entries.count == 6, "entries: \(manifest.entries.map { fp($0) })")
    }

    // MARK: Derivation refuses a repeated declaration

    static let header = "@_exported import Kit\nimport Swift\n\n"

    static func member(_ type: String) -> String {
        """
        extension Kit::Box {
            @_disfavoredOverload
            @_transparent public func לייג(_ value: \(type)) {
                self.put(value)
            }
        }

        """
    }

    static func derive(_ text: String) throws -> [DictionaryEntry] {
        try BibliotekDictionary.derive(
            from: [SourceText(text: text, file: W07Review.wrapperPath)], config: try W07Review.config(Self.directory))
    }

    @Test(arguments: ["__owned Swift::Int", "Swift::Int"])
    func derivingFromSourcesThatRepeatADeclarationIsRefused(_ secondType: String) throws {
        // Lines: 1-3 header, 4-9 the first wrapper, 10 empty, 11-16 the repeat (attribute on 12).
        let text = Self.header + Self.member("__owned Swift::Int") + "\n" + Self.member(secondType)
        let error = thrownBibliotekError { try Self.derive(text) }
        guard case .notAWrapperForm(let location, _) = error else {
            Issue.record("expected notAWrapperForm at line 12, got \(error.map { fp($0) } ?? "no error")")
            return
        }
        #expect(fp(location) == fp(Loc(file: W07Review.wrapperPath, line: 12)), "location \(fp(location))")
    }

    @Test func overloadsThatDifferInTypeStillMergeIntoOneEntry() throws {
        let text = Self.header + Self.member("Swift::Int") + "\n" + Self.member("Swift::Double")
        let entries = try Self.derive(text)
        #expect(
            entries.map { W07.triple($0) }
                == [try W07.triple("#module", "Kit", "\u{05F4}קיט"), try W07.triple("Kit.Box", "put(_:)", "לייג(_:)")])
    }
}

/// Every review fixture's generated sources pass the form check and give back the manifest's
/// dictionary 2 (W07.1 and W07.3 on the new forms: the added attribute, the forwarded setters, the
/// protocol aliases).
@Suite struct W07_8_FormsAndDerivation {

    @Test(arguments: ["disfavored", "ownership", "mutable", "aliases"])
    func generatedSourcesPassTheFormCheckAndDeriveTheManifest(_ directory: String) throws {
        let generation = try W07Review.generate(directory)
        for file in generation.files {
            let violations = BibliotekFormCheck.violations(in: SourceText(text: file.text, file: file.path))
            #expect(violations.map { fp($0) } == [], "\(directory) \(fp(file.path))")
        }
        let derived = try BibliotekDictionary.derive(
            from: generation.files.map { SourceText(text: $0.text, file: $0.path) },
            config: try W07Review.config(directory))
        #expect(
            derived.map { W07.triple($0) } == generation.manifest.dictionaryEntries.map { W07.triple($0) },
            "\(directory): derived dictionary 2")
    }
}
