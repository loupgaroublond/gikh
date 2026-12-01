// Task 0139 (plan P4 b): the property-wrapper initializers are selected "as whole overload families". Measured
// (evidence/W07/gen2-tests-report.md §3): the cli's `@Option(…) var top = 3` and `@Flag(…) var x = false` use
// `Option.init(wrappedValue:name:parsing:help:completion:)` and `Flag.init(wrappedValue:name:help:)`, which were
// not selected (the index marks the attribute's initializer call implicit when the property has an initial
// value, so `gikh scan` never listed them); the two are selected, and D-0084's completion adds what a call of the
// same shape can confuse with them. This suite pins that completion sees through the English `wrappedValue`
// label once rule 1 of T0139_1 holds for extensions: `@Flag(help: …) var x = …` writes the shape
// `(wrappedValue:help:)`, which `init(wrappedValue:name:help:)` and `init(wrappedValue:help:)` share.
// Fixture: Tests/Fixtures/T0139/wrappers/. At the head the first test fails (the family is completed, but with
// the translated label); the second passes.

import Testing
import GikhCore

@Suite struct T0139_2_PropertyWrapperFamilies {

    @Test func completionAddsTheSiblingOfTheSameShapeWithTheLabelEnglish() throws {
        let generation = try GenFixture.t0139.generate("wrappers")
        #expect(
            GenFixture.entryRows(generation.manifest, namespace: "Kit.Flag") == [
                GenFixture.entryRow("Kit.Flag", "init(wrappedValue:help:)", "(wrappedValue:הילף:)", "init"),
                GenFixture.entryRow("Kit.Flag", "init(wrappedValue:name:help:)", "(wrappedValue:נאמען:הילף:)", "init"),
            ])
        #expect(
            GenFixture.blocks(generation, containing: "init<Element>(wrappedValue: [Element]") == [
                """
                extension Kit::Flag {
                    @_transparent public init<Element>(wrappedValue: [Element], הילף help: Swift::String? = nil) where Value == [Element], Element : Swift::Hashable {
                        self.init(wrappedValue: wrappedValue, help: help)
                    }
                }
                """
            ])
    }

    @Test func anInitializerNoCallOfTheSelectedShapesReachesIsNotAdded() throws {
        // `Flag.init(count:)` shares no shape with the selected initializer.
        let manifest = try GenFixture.t0139.generate("wrappers").manifest
        #expect(!manifest.entries.contains { $0.namespace.path == "Kit.Flag" && $0.english.text == "init(count:)" })
    }
}
