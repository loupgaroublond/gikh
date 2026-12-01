// Task 0139 (plan P4, Q12): the initializers of a property-wrapper type that are declared in EXTENSIONS of it.
// `@Option var top = 3` makes the compiler call `init(wrappedValue:…)` on the attribute's type by that name; a
// wrapper serves the attribute only if its first label is still `wrappedValue`. The generator has the rule
// (BG §7.1, `wrappedValue` stays English in an initializer of a `@propertyWrapper` type) but applied it only to
// initializers declared in the type's own body; every ArgumentParser initializer the cli app uses is declared in
// an `extension ArgumentParser::Option/Flag/Argument`. Measured (evidence/W07/gen2-tests-report.md §3):
//  * a wrapper initializer in an extension of the original type does serve the attribute (`@״אַרגומענט(הילף:)`
//    compiles at the head), so no B→C context and no English initializer is needed;
//  * with the label kept, the wrapper must write the parameter name ONCE when the original's internal name is
//    also `wrappedValue`: `init(wrappedValue wrappedValue: …)` is the warning "extraneous duplicate parameter
//    name", an error in this package's build (warnings as errors);
//  * with both, plus two selected signatures, the cli app's 11 errors are gone.
//
// Rules pinned here, for an initializer of a type the same interface declares `@propertyWrapper`, wherever the
// initializer is declared (body or extension, constrained or not):
//  1. the label `wrappedValue` is not translated and needs no word; the manifest's Yiddish signature carries it;
//  2. the parameter is written `wrappedValue: T` when the internal name is the same, `wrappedValue <internal>: T`
//     otherwise, and the body forwards the internal name;
//  3. D-0061 item 2(b) treats the label as one a call need not write in Yiddish: the wrapper is disfavored when
//     every other labelled parameter has a default, and not when one has none;
//  4. a type that is no property wrapper gets no such treatment: its `wrappedValue` label is translated.
// Fixture: Tests/Fixtures/T0139/wrappers/. At the head rules 1 to 3 fail (the label comes out as
// `איינגעוויקלט־ווערט`); rule 4's test passes.

import Testing
import GikhCore

@Suite struct T0139_1_PropertyWrapperExtensions {

    static func generation() throws -> BibliotekGeneration { try GenFixture.t0139.generate("wrappers") }

    @Test func theManifestKeepsTheLabelEnglishInEveryExtensionInitializer() throws {
        let manifest = try Self.generation().manifest
        #expect(
            GenFixture.entryRows(manifest, namespace: "Kit.Option") == [
                GenFixture.entryRow("Kit.Option", "init(name:help:)", "(נאמען:הילף:)", "init"),
                GenFixture.entryRow("Kit.Option", "init(wrappedValue:name:help:)", "(wrappedValue:נאמען:הילף:)", "init"),
                GenFixture.entryRow("Kit.Option", "init(wrappedValue:scale:)", "(wrappedValue:מאס:)", "init"),
            ])
        #expect(
            GenFixture.entryRows(manifest, namespace: "Kit.Flag").contains(
                GenFixture.entryRow("Kit.Flag", "init(wrappedValue:name:help:)", "(wrappedValue:נאמען:הילף:)", "init")))
        #expect(manifest.unwrapped.isEmpty, "\(GenFixture.unwrappedRows(manifest))")
    }

    @Test func theParameterIsWrittenOnceWhenItsInternalNameIsTheLabel() throws {
        let generation = try Self.generation()
        #expect(
            GenFixture.blocks(generation, containing: "init(wrappedValue: Value, נאמען") == [
                """
                extension Kit::Option where Value : Swift::Hashable {
                    @_transparent public init(wrappedValue: Value, נאמען name: Swift::String = "", הילף help: Swift::String? = nil) {
                        self.init(wrappedValue: wrappedValue, name: name, help: help)
                    }
                }
                """
            ])
        #expect(
            GenFixture.blocks(generation, containing: "init(wrappedValue: Swift::Bool, נאמען") == [
                """
                extension Kit::Flag where Value == Swift::Bool {
                    @_transparent public init(wrappedValue: Swift::Bool, נאמען name: Swift::String = "", הילף help: Swift::String? = nil) {
                        self.init(wrappedValue: wrappedValue, name: name, help: help)
                    }
                }
                """
            ])
        for file in generation.files {
            #expect(W07Review.count("wrappedValue wrappedValue", in: file.text) == 0, "\(file.path): the name is written twice")
        }
    }

    @Test func aDifferentInternalNameIsKeptAndForwarded() throws {
        #expect(
            GenFixture.blocks(try Self.generation(), containing: "wrappedValue _wrappedValue") == [
                """
                extension Kit::Option {
                    @_transparent public init<T>(wrappedValue _wrappedValue: T?, נאמען name: Swift::String = "", הילף help: Swift::String? = nil) where Value == T?, T : Swift::Hashable {
                        self.init(wrappedValue: _wrappedValue, name: name, help: help)
                    }
                }
                """
            ])
    }

    /// (marker, disfavored): D-0061 item 2(b) with `wrappedValue` as a label English writes too.
    static let ranking: [(String, Bool)] = [
        ("init(wrappedValue: Value, נאמען name: Swift::String = \"\"", true),
        ("init<T>(wrappedValue _wrappedValue: T?", true),
        ("init(wrappedValue: Swift::Bool, נאמען", true),
        ("init(wrappedValue: Value, מאס scale: Swift::Int)", false),
    ]

    @Test func theWrapperIsDisfavoredExactlyWhenEveryOtherLabelHasADefault() throws {
        let generation = try Self.generation()
        for (marker, disfavored) in Self.ranking {
            let blocks = GenFixture.blocks(generation, containing: marker, withoutDisfavored: false)
            #expect(blocks.count == 1, "\(blocks.count) wrappers for \(fp(marker))")
            guard let block = blocks.first else { continue }
            let total = W07Review.count("@_disfavoredOverload", in: block)
            #expect(total == (disfavored ? 1 : 0), "\(fp(marker)): \(total) attributes")
            if disfavored {
                #expect(W07Review.count("    @_disfavoredOverload @_transparent public init", in: block) == 1, "\(fp(marker)): not leading")
            }
        }
    }

    @Test func aTypeThatIsNoPropertyWrapperHasItsLabelTranslated() throws {
        let generation = try Self.generation()
        #expect(
            GenFixture.entryRows(generation.manifest, namespace: "Kit.Box") == [
                GenFixture.entryRow("Kit.Box", "init(wrappedValue:name:)", "(איינגעוויקלט־ווערט:נאמען:)", "init")
            ])
        #expect(
            GenFixture.blocks(generation, containing: "extension Kit::Box") == [
                """
                extension Kit::Box {
                    @_transparent public init(איינגעוויקלט־ווערט wrappedValue: Swift::Int, נאמען name: Swift::String = "") {
                        self.init(wrappedValue: wrappedValue, name: name)
                    }
                }
                """
            ])
    }
}
