// Task 0157, the generator (report: evidence/W09/0157-0158-tests-report.md). A static wrapper generated into
// `extension P where Self == T` (P a protocol) is what the English implicit member `.E` reaches in a context typed
// by P (`foregroundStyle(.red)`, `formatted(.iso8601)`). Its body `Self.E` is a lookup on the concrete type T,
// which prefers T's own member (`Color.red`) and then the most refined protocol's
// (`ParseableFormatStyle.iso8601`): the wrapper reaches another declaration than the English it stands for.
//
// The rule these tests pin, on the fixture library `Kit` (Tests/Fixtures/T0157/kit/; no SDK, no subprocess):
// a static property or static function in an extension of a protocol whose `where` clause has `Self == T` is
// written
//
//     public static var Y: R {
//         @_transparent get {
//             @_transparent func viaProtocol<S: M::P>(_ s: S) -> S[ where S.A == Self.A, …] { s }
//             let member = viaProtocol(.E)
//             return member
//         }
//     }
//
// (a function: the same three lines as its body, with `.E(<args>)`). `M::P` is the extended type as the
// extension line writes it; `A …` are P's own associated types whose names do not begin with `_`, in interface
// order (none: no `where`). Every other declaration is written as before. No Swift API is assumed beyond the
// head's.
//
// RED at the head: the seven wrappers of that shape are written `Self.E`. The controls pass at the head.

import Testing
import GikhCore

@Suite struct T0157_1_ProtocolStatics {

    static func yiddish(_ generation: BibliotekGeneration, _ namespace: String, _ english: String) throws -> String {
        try T0157.entry(generation.manifest, namespace, english).yiddish.baseName
    }

    static let styleHelper =
        "            @_transparent func viaProtocol<S: Kit::Style>(_ s: S) -> S where S.Input == Self.Input, S.Output == Self.Output { s }"

    static func property(_ header: String, _ name: String, _ type: String, helper: String, english: String) -> String {
        """
        \(header) {
            public static var \(name): \(type) {
                @_transparent get {
        \(helper)
                    let member = viaProtocol(.\(english))
                    return member
                }
            }
        }
        """
    }

    // MARK: The new form

    @Test(arguments: ["red", "faint", "only"])
    func aStaticPropertyGoesThroughTheProtocol(_ english: String) throws {
        let generation = try T0157.generation()
        let text = try T0157.wrapper(generation).text
        let expected = Self.property(
            "extension Kit::Style where Self == Kit::Ink", try Self.yiddish(generation, "Kit.Style", english), "Kit::Ink",
            helper: Self.styleHelper, english: english)
        #expect(T0157.blocks(text, containing: expected).count == 1, "\(english): \(T0157.blocks(text, containing: "." + english))")
    }

    @Test func aNameDeclaredForSeveralSelfTypesIsWrittenOncePerType() throws {
        // `standard` is declared for `Self == Ink` and for `Self == Paint` (as `iso8601` is for two types): the
        // associated types in the helper's `where` are what tells them apart.
        let generation = try T0157.generation()
        let text = try T0157.wrapper(generation).text
        let name = try Self.yiddish(generation, "Kit.Style", "standard")
        for type in ["Kit::Ink", "Kit::Paint"] {
            let expected = Self.property(
                "extension Kit::Style where Self == \(type)", name, type, helper: Self.styleHelper, english: "standard")
            #expect(T0157.blocks(text, containing: expected).count == 1, "\(type)")
        }
    }

    @Test func aProtocolWithoutAssociatedTypesHasNoRequirement() throws {
        let generation = try T0157.generation()
        let text = try T0157.wrapper(generation).text
        let expected = Self.property(
            "extension Kit::Mark where Self == Kit::Dot", try Self.yiddish(generation, "Kit.Mark", "dot"), "Kit::Dot",
            helper: "            @_transparent func viaProtocol<S: Kit::Mark>(_ s: S) -> S { s }", english: "dot")
        #expect(T0157.blocks(text, containing: expected).count == 1, "\(T0157.blocks(text, containing: ".dot"))")
    }

    @Test func aStaticFunctionGoesThroughTheProtocolWithItsArguments() throws {
        let generation = try T0157.generation()
        let text = try T0157.wrapper(generation).text
        let name = try Self.yiddish(generation, "Kit.Style", "tinted(_:)")
        let expected = """
            extension Kit::Style where Self == Kit::Ink {
                @_transparent public static func \(name)(_ level: Swift::Int) -> Kit::Ink {
                    @_transparent func viaProtocol<S: Kit::Style>(_ s: S) -> S where S.Input == Self.Input, S.Output == Self.Output { s }
                    let member = viaProtocol(.tinted(level))
                    return member
                }
            }
            """
        #expect(T0157.blocks(text, containing: expected).count == 1, "\(T0157.blocks(text, containing: "tinted"))")
    }

    @Test func exactlyTheSevenWrappersOfThatShapeHaveTheForm() throws {
        let text = try T0157.wrapper(try T0157.generation()).text
        #expect(W07Review.count("func viaProtocol<", in: text) == 7)
        #expect(W07Review.count("let member = viaProtocol(.", in: text) == 7)
        #expect(W07Review.count("return member\n", in: text) == 7)
        // Every block that has the helper is an extension with `Self ==`, and every such extension has it.
        let constrained = T0157.selfEqualityBlocks(text)
        #expect(constrained.count == 7)
        #expect(constrained.allSatisfy { $0.contains("func viaProtocol<") })
        #expect(constrained.allSatisfy { !$0.contains("Self.red") && !$0.contains("        Self.") })
    }

    // MARK: Controls (pass at the head)

    @Test func theConcreteTypesOwnStaticsKeepSelf() throws {
        // `Ink.red` named on the type is the type's own member in English too.
        let generation = try T0157.generation()
        let text = try T0157.wrapper(generation).text
        for english in ["red", "blue"] {
            let expected = """
                extension Kit::Ink {
                    public static var \(try Self.yiddish(generation, "Kit.Ink", english)): Kit::Ink {
                        @_transparent get {
                            Self.\(english)
                        }
                    }
                }
                """
            #expect(T0157.blocks(text, containing: expected).count == 1, "\(english)")
        }
    }

    @Test func aStaticOfAnUnconstrainedProtocolExtensionKeepsSelf() throws {
        let generation = try T0157.generation()
        let text = try T0157.wrapper(generation).text
        let expected = """
            extension Kit::Style {
                public static var \(try Self.yiddish(generation, "Kit.Style", "family")): Swift::String {
                    @_transparent get {
                        Self.family
                    }
                }
            }
            """
        #expect(T0157.blocks(text, containing: expected).count == 1, "\(T0157.blocks(text, containing: "family"))")
    }

    @Test func theManifestKnowsNothingOfTheForm() throws {
        let generation = try T0157.generation()
        #expect(!generation.manifest.text.contains("viaProtocol"))
        let rows = GenFixture.entryRows(generation.manifest, namespace: "Kit.Style").map {
            String($0.split(separator: " ").prefix(2).joined(separator: " ")) + " " + String($0.split(separator: " ").last ?? "")
        }
        #expect(
            rows == [
                "Kit.Style faint var", "Kit.Style family var", "Kit.Style only var", "Kit.Style red var",
                "Kit.Style standard var", "Kit.Style tinted(_:) func",
            ], "\(rows)")
        #expect(generation.manifest.unwrapped.isEmpty, "\(GenFixture.unwrappedRows(generation.manifest))")
    }

    // MARK: The whole file (both tasks)

    @Test func theGeneratedWrapperIsTheExpectedFile() throws {
        // Tests/Fixtures/T0157/expected/wrapper.swift.txt: the wrapper of `Kit` with the forms of tasks 0157 and
        // 0158 (T0158_1_ModifyAccessors reads the same file). Compared line by line so a failure names the line.
        let generation = try T0157.generation()
        let actual = try T0157.wrapper(generation).text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        let expected = try T0157.fixture.text("expected/wrapper.swift.txt")
            .split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        #expect(actual.count == expected.count, "\(actual.count) lines, expected \(expected.count)")
        for (index, (a, e)) in zip(actual, expected).enumerated() where a != e {
            Issue.record("line \(index + 1): \(fp(a)), expected \(fp(e))")
            break
        }
    }
}
