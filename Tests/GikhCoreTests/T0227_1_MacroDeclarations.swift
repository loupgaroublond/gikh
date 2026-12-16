// Task 0227 (tests first; report: evidence/W11/0227-tests-report.md), part 1: the generator writes a Yiddish macro
// declaration for each of `State`, `Observable`, `Model`, `Query` and `Predicate` into the wrapper module of the
// macro's framework, beside the typealias of the same name (docs/w11-plan.md §1.3 S1, §2.1; task 0227).
//
// What the implementation must do (the reading these tests pin; the open choices are in the report):
//  * `gikh bridge --generate` reads `macro` declarations of an interface (today it skips them, BG §6.2 "Not counted").
//    A macro is selected by the name its type or macro has in `selection.yaml` (`{namespace: Kit, english: State}`;
//    `{namespace: Kit, english: Model}` for a macro that has no type): every macro of that name in that namespace is a
//    candidate. A macro is declared only for the five names; the others (`Attribute`, `Transient`, `Relationship`,
//    any other) are written nowhere.
//  * The declaration is the SDK's with the name replaced by the Yiddish name of the dictionary-2 entry (`״צושטאַנד`)
//    and the argument labels by their Yiddish (as the wrapper initializer of the same type has them);
//    `@attached(…)`/`@freestanding(…)` roles, `names:` and `conformances:` lists, generic parameters, constraints and
//    the `#externalMacro(module:type:)` are copied as the interface prints them (whitespace aside).
//  * A labelled overload is declared only where the library has the matching Yiddish-labelled initializer (S2:
//    the expansion calls `.init(סאָרטירן: …)`); `Query(order:)` has no wrapped initializer here, so it is not declared.
//
// Fixture: Tests/Fixtures/T0227/{kit,model,lexicon}, no SDK, no subprocess. The five Yiddish words are the real ones.
//
// RED at the head: no macro is declared (every test that looks for a declaration). GREEN controls (pass at the
// head and must keep passing): the typealiases are unchanged, the out-of-scope macros are not declared, the
// unmatched `Query(order:)` is not declared, generation is deterministic.

import Foundation
import Testing
import GikhCore

@Suite struct T0227_1_MacroDeclarations {

    static let fixture = GenFixture(area: "T0227")

    /// One generated text with whitespace runs collapsed to one space and no space inside parentheses, so that the
    /// SDK's multi-line `#externalMacro(\n    module: …\n)` and a one-line form compare equal.
    static func normalized(_ text: String) -> String {
        var result = text.split(whereSeparator: { $0 == " " || $0 == "\n" || $0 == "\t" }).joined(separator: " ")
        result = result.replacingOccurrences(of: "( ", with: "(").replacingOccurrences(of: " )", with: ")")
        return result
    }

    /// The normalized declaration blocks of every generated file that declare a macro named `name`
    /// (`public macro <name>(` or `public macro <name><`).
    static func macroBlocks(_ generation: BibliotekGeneration, _ name: String) -> [(file: String, block: String)] {
        generation.files.flatMap { file in
            W07Review.declarationBlocks(file.text).map { (file: file.path, block: normalized($0)) }
        }.filter {
            W07Review.count("public macro \(name)(", in: $0.block) + W07Review.count("public macro \(name)<", in: $0.block) > 0
        }
    }

    /// Every macro name the generated files declare, in order of appearance.
    static func declaredMacroNames(_ generation: BibliotekGeneration) -> [String] {
        var names: [String] = []
        for file in generation.files {
            for block in W07Review.declarationBlocks(file.text) {
                var rest = Substring(normalized(block))
                while let range = rest.range(of: "public macro ") {
                    rest = rest[range.upperBound...]
                    let name = rest.prefix { $0 != "(" && $0 != "<" && $0 != " " }
                    names.append(String(name))
                }
            }
        }
        return names
    }

    static func generate(_ directory: String) throws -> BibliotekGeneration { try fixture.generate(directory) }

    // MARK: 1. Each of the five is declared, with the SDK's roles, names, conformances and `#externalMacro`

    struct Expected: Sendable, CustomStringConvertible {
        let directory: String
        let name: String
        let roles: String
        let tail: String
        let typealiasName: String
        var description: String { name }
    }

    static let expected: [Expected] = [
        Expected(
            directory: "kit", name: "\u{05F4}צושטאַנד",
            roles: "@attached(accessor, names: named(init), named(get), named(set)) @attached(peer, names: prefixed(`_`), prefixed(__), prefixed(`$`))",
            tail: "= #externalMacro(module: \"SwiftUIMacros\", type: \"StateMacro\")",
            typealiasName: "\u{05F4}צושטאַנד"),
        Expected(
            directory: "kit", name: "\u{05F4}באַאָבאַכטבאַר",
            roles: "@attached(member, names: named(_$observationRegistrar), named(access), named(withMutation), named(shouldNotifyObservers)) @attached(memberAttribute) @attached(extension, conformances: Kit::Observable)",
            tail: "= #externalMacro(module: \"ObservationMacros\", type: \"ObservableMacro\")",
            typealiasName: "\u{05F4}באַאָבאַכטבאַר"),
        Expected(
            directory: "model", name: "\u{05F4}מאָדעל",
            roles: "@attached(member, conformances: Kit::Observable, Kit::PersistentModel, Swift::Sendable, names: named(_$backingData), named(persistentBackingData), named(schemaMetadata), named(init), named(_$observationRegistrar), named(_SwiftDataNoType), named(access), named(withMutation)) @attached(memberAttribute) @attached(extension, conformances: Kit::Observable, Kit::PersistentModel, Swift::Sendable)",
            tail: "= #externalMacro(module: \"SwiftDataMacros\", type: \"PersistentModelMacro\")",
            typealiasName: ""),
        Expected(
            directory: "kit", name: "\u{05F4}אָנפֿרעג",
            roles: "@attached(accessor) @attached(peer, names: prefixed(`_`))",
            tail: "= #externalMacro(module: \"SwiftDataMacros\", type: \"QueryMacro\")",
            typealiasName: "\u{05F4}אָנפֿרעג"),
        Expected(
            directory: "kit", name: "\u{05F4}פּרעדיקאַט",
            roles: "@freestanding(expression)",
            tail: "= #externalMacro(module: \"FoundationMacros\", type: \"PredicateMacro\")",
            typealiasName: "\u{05F4}פּרעדיקאַט"),
    ]

    /// Passes when the generator declares `public macro <Yiddish name>` with the interface's roles, names and
    /// conformances before it and the interface's `#externalMacro(module:type:)` after it.
    @Test(arguments: expected)
    func theMacroIsDeclaredLikeTheSDKs(_ item: Expected) throws {
        let generation = try Self.generate(item.directory)
        let blocks = Self.macroBlocks(generation, item.name)
        #expect(!blocks.isEmpty, "no `public macro \(item.name)` in the generated files \(generation.files.map(\.path))")
        #expect(
            blocks.contains { $0.block.hasPrefix(item.roles + " public macro \(item.name)") },
            "no declaration starts with the SDK's roles `\(item.roles)`: \(blocks.map(\.block))")
        #expect(
            blocks.allSatisfy { W07Review.count(item.tail, in: $0.block) == 1 },
            "a declaration does not name the SDK's `\(item.tail)`: \(blocks.map(\.block))")
    }

    /// Beside the typealias of the same name, in the wrapper module of the macro's framework (S1: the attribute
    /// resolves to the macro, as SwiftUI's `State` does).
    @Test(arguments: expected.filter { !$0.typealiasName.isEmpty })
    func theMacroIsInTheFileOfTheTypealiasOfTheSameName(_ item: Expected) throws {
        let generation = try Self.generate(item.directory)
        let aliasFiles = generation.files.filter { W07Review.count("public typealias \(item.typealiasName)", in: $0.text) > 0 }
        #expect(aliasFiles.count == 1, "\(aliasFiles.map(\.path))")
        let macroFiles = Self.macroBlocks(generation, item.name).map(\.file)
        #expect(!macroFiles.isEmpty, "no macro declaration")
        #expect(Set(macroFiles) == Set(aliasFiles.map(\.path)), "macro in \(macroFiles), typealias in \(aliasFiles.map(\.path))")
    }

    @Test func aMacroWithoutATypeIsDeclaredInTheWrapperOfItsNamespace() throws {
        // `Model` has no type: selecting `Kit` + `Model` selects the macro; it goes to the wrapper module of Kit.
        let generation = try Self.generate("model")
        let files = Self.macroBlocks(generation, "\u{05F4}מאָדעל").map(\.file)
        #expect(files == [W07Review.wrapperPath.replacingOccurrences(of: "קיט", with: "געצייג")], "\(files)")
    }

    // MARK: 2. Query: the unlabelled form, and the labelled one where the library has the Yiddish initializer

    @Test func queryHasAnUnlabelledDeclaration() throws {
        let blocks = Self.macroBlocks(try Self.generate("kit"), "\u{05F4}אָנפֿרעג")
        #expect(blocks.contains { W07Review.count("public macro \u{05F4}אָנפֿרעג() =", in: $0.block) == 1 }, "\(blocks.map(\.block))")
    }

    @Test func queryHasTheLabelledDeclarationWhereTheInitializerIsWrapped() throws {
        // The wrapper `Query.init(פֿילטרירן:סאָרטירן:טראַנזאַקציע:)` exists (fixture selection), so the macro of that
        // shape is declared, with the labels the initializer has: the expansion copies them (S2).
        let blocks = Self.macroBlocks(try Self.generate("kit"), "\u{05F4}אָנפֿרעג")
        let wanted =
            "public macro \u{05F4}אָנפֿרעג<Element>(פֿילטרירן filter: Kit::Predicate<Element>? = nil, "
            + "סאָרטירן descriptors: [Kit::SortDescriptor<Element>] = [], "
            + "טראַנזאַקציע transaction: Kit::Transaction? = nil) = #externalMacro(module: \"SwiftDataMacros\", type: \"QueryMacro\") "
            + "where Element : Kit::PersistentModel"
        #expect(blocks.contains { W07Review.count(wanted, in: $0.block) == 1 }, "\(blocks.map(\.block))")
    }

    @Test func aLabelledQueryOverloadWithoutAWrappedInitializerIsNotDeclared() throws {
        // Control. `Query(order:)` of the fixture has no initializer of that shape; a Yiddish declaration of it
        // would call an initializer the library does not have (S2, risk 3 of docs/w11-plan.md §4).
        let generation = try Self.generate("kit")
        for file in generation.files {
            let text = Self.normalized(file.text)
            #expect(W07Review.count("public macro \u{05F4}אָנפֿרעג(סדר", in: text) == 0, "\(file.path)")
            #expect(W07Review.count("order: Swift::Int) = #externalMacro", in: text) == 0, "\(file.path)")
        }
    }

    // MARK: 3. Only the five

    @Test func exactlyTheFiveAreDeclaredAndNoOther() throws {
        let kit = Self.declaredMacroNames(try Self.generate("kit"))
        #expect(Set(kit) == ["\u{05F4}צושטאַנד", "\u{05F4}באַאָבאַכטבאַר", "\u{05F4}אָנפֿרעג", "\u{05F4}פּרעדיקאַט"], "\(kit)")
        #expect(kit.filter { $0 == "\u{05F4}אָנפֿרעג" }.count == 2, "Query() and the labelled one: \(kit)")
    }

    @Test func theModelFixtureDeclaresModelAlone() throws {
        // `Model` has no type: today selecting it fails (`selectedSymbolNotFound`, macros are not symbols).
        let model = Self.declaredMacroNames(try Self.generate("model"))
        #expect(model == ["\u{05F4}מאָדעל"], "\(model)")
    }

    @Test func theOutOfScopeMacrosAreWrittenNowhere() throws {
        // Control (task 0229, S3): `Attribute`, `Transient`, `Relationship` and any other macro are not declared,
        // whatever the selection; their implementation types are named in no generated file.
        for directory in ["kit"] {
            let generation = try Self.generate(directory)
            for file in generation.files {
                for marker in ["AttributeMacro", "TransientMacro", "RelationshipMacro", "TagMacro", "KitMacros"] {
                    #expect(W07Review.count(marker, in: file.text) == 0, "\(directory) \(file.path) names \(marker)")
                }
            }
        }
    }

    // MARK: 4. Nothing else moves

    @Test func theTypealiasesAreUnchanged() throws {
        // Control: the macros are added beside the aliases; the aliases and the wrapper extension stay as they were.
        let generation = try Self.generate("kit")
        let file = try GenFixture.file(generation, containing: "public typealias \u{05F4}צושטאַנד<Value> = Kit::State<Value>")
        for line in [
            "public typealias \u{05F4}באַאָבאַכטבאַר = Kit::Observable",
            "public typealias \u{05F4}פּרעדיקאַט<each Input> = Kit::Predicate<repeat each Input>",
            "public typealias \u{05F4}אָנפֿרעג<Element, Result> = Kit::Query<Element, Result> where Element : Kit::PersistentModel",
            "extension Kit::Query {",
        ] {
            #expect(W07Review.count(line, in: file.text) == 1, "\(line)")
        }
    }

    @Test func theManifestHasNoEntryForAMacro() throws {
        // Control: macros are dictionary 5's business (BG §12) and stay out of dictionary 2: the entries of the
        // fixture are the eight of the types and the initializer.
        let rows = GenFixture.entryRows(try Self.generate("kit").manifest)
        #expect(rows.count == 8, "\(rows)")
        #expect(rows.allSatisfy { !$0.hasSuffix(" macro") }, "\(rows)")
    }

    @Test func generationIsDeterministic() throws {
        // Control (and, once macros are declared, the check that their order is stable): two runs agree byte for byte.
        for directory in ["kit"] {
            let first = try Self.generate(directory)
            let second = try Self.generate(directory)
            #expect(first.files.map(\.path) == second.files.map(\.path))
            for (a, b) in zip(first.files, second.files) {
                #expect(Array(a.text.utf8) == Array(b.text.utf8), "\(directory) \(a.path)")
            }
            #expect(GenFixture.entryRows(first.manifest) == GenFixture.entryRows(second.manifest))
        }
    }
}
