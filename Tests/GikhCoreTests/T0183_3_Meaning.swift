// Task 0183 (D-0139): what a program MEANS after `gikh to-hybrid` when it declares initializers with labels
// of the variadic initializers of `ModelContainer`, `Schema` and `ModelConfiguration`.
// Tests/Fixtures/T0183/meaning/<case>: `english/` is a runnable program whose own initializers print;
// `gikh/` is `gikh to-yiddish` of it, regenerated at the tree of the activation commit (Fixtures/T0183/README.md), unedited. Each case is converted by the `gikh` of this
// build with the compiled dictionaries, compiled as `gikh compile` compiles, and run; Mode C must print what
// the English prints. The probe names are those of evidence/W08/0183-twin-report.md §3.
//
// Three suites, each serialized (every test runs the compiler twice):
// - T0183_3_Meaning: an own initializer on the library type, through aliases, in protocol extensions, and the
//   seven programs of review 29 that were SILENT under the refusal rule of D-0133/D-0137 (h02–h05, h07, h10,
//   h11); the declaration and the calls in several files, with the computed facts and with `--no-target-facts`
//   (the twin needs no fact);
// - T0183_3_MeaningOwnTypes: types of the program with every call form, implicit `.init` included (review
//   28's F3: refused at c5959250 by the rejected label), and the shapes of the twin that only the compiler
//   can judge: failable, throwing, async, `inout`, `@autoclosure`, isolation, a class, an actor, `@Model`;
// - T0183_4_Limits (its own file).
//
// At c5959250, measured (evidence/W08/0183-red-run.log): every test here fails but the controls named so.

import Foundation
import Testing

enum T0183Programs {
    static let fixtures: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/T0183/meaning")
        .standardizedFileURL

    enum Outcome: Equatable, CustomStringConvertible {
        /// The program's output, its lines joined by one space.
        case printed(String)
        /// `to-hybrid` or `swiftc`, and what it wrote to standard error.
        case refused(String, String)
        var description: String {
            switch self {
            case .printed(let text): return "printed \(text.debugDescription)"
            case .refused(let step, let errors): return "refused at \(step): \(errors.suffix(600))"
            }
        }
    }

    static func flat(_ output: String) -> String {
        output.split(whereSeparator: \.isNewline).joined(separator: " ")
    }

    static func swiftc(_ arguments: [String], in directory: URL) throws -> W08R.ProcessResult {
        try W08R.run(URL(filePath: "/usr/bin/xcrun"), ["swiftc", "-swift-version", "6"] + arguments, in: directory)
    }

    static func files(_ directory: URL, _ suffix: String) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: directory.path).filter { $0.hasSuffix(suffix) }.sorted()
            .map { directory.appending(path: $0).path }
    }

    static func english(_ name: String, in work: URL) throws -> String {
        let executable = work.appending(path: "english-program")
        let built = try swiftc(try files(fixtures.appending(path: "\(name)/english"), ".swift") + ["-o", executable.path], in: work)
        #expect(built.status == 0, "the English program of \(name) does not compile: \(built)")
        guard built.status == 0 else { return "" }
        return flat(try W08R.run(executable, [], in: work).standardOutput)
    }

    /// Mode B → Mode C in `output`; nil when `to-hybrid` says no.
    static func convert(_ source: URL, to output: URL, _ extra: [String], in work: URL) throws -> W08R.ProcessResult {
        let gikh = try W08R.gikhExecutable()
        let converted = try W08R.run(gikh, ["to-hybrid", source.path, "-o", output.path] + extra, in: work)
        guard converted.status == 0 else { return converted }
        let implicit = try W08R.run(gikh, ["implicit-imports", output.appending(path: "_GikhImplicitImports.swift").path], in: work)
        #expect(implicit.status == 0, "\(implicit)")
        return converted
    }

    /// Mode B → Mode C → a program → its output.
    static func modeC(_ name: String, _ extra: [String], in work: URL) throws -> Outcome {
        let source = work.appending(path: "b")
        try FileManager.default.copyItem(at: fixtures.appending(path: "\(name)/gikh"), to: source)
        let output = work.appending(path: "c")
        let converted = try convert(source, to: output, extra, in: work)
        guard converted.status == 0 else { return .refused("to-hybrid", converted.standardError) }
        let products = try W08R.gikhExecutable().deletingLastPathComponent().path
        let executable = work.appending(path: "program")
        let built = try swiftc(
            try files(output, ".swift") + ["-I", products, "-L", products, "-lביבליאָטעק", "-o", executable.path], in: work)
        guard built.status == 0 else { return .refused("swiftc", built.standardError) }
        return .printed(flat(try W08R.run(executable, [], in: work).standardOutput))
    }

    /// The English program prints `expected`; returns what Mode C does.
    static func run(
        _ name: String, _ extra: [String] = [], english expected: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> Outcome {
        let work = try W08R.temporaryDirectory("t0183")
        defer { try? FileManager.default.removeItem(at: work) }
        let english = try Self.english(name, in: work)
        #expect(english == expected, "the English program of \(name)", sourceLocation: sourceLocation)
        return try modeC(name, extra, in: work)
    }

    /// The English program prints `expected` and so does Mode C.
    static func expectRight(
        _ name: String, _ extra: [String] = [], prints expected: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let outcome = try run(name, extra, english: expected, sourceLocation: sourceLocation)
        #expect(outcome == .printed(expected), "\(name): Mode C \(outcome)", sourceLocation: sourceLocation)
    }
}

@Suite(.serialized) struct T0183_3_Meaning {

    // MARK: An own initializer in an extension of the library type

    /// Control (right at c5959250): `init(named:isStoredInMemoryOnly:)` beside the framework's call (n3).
    @Test func control_anOwnInitializerWithAnEntryLabelAndALabelOfItsOwn() throws {
        try T0183Programs.expectRight("library-two-labels", prints: "1 own 2 done")
    }

    /// q01: `T.self.init(l: …)`, the first new call form.
    @Test func theTypeDotSelfDotInit() throws {
        try T0183Programs.expectRight("self-init", prints: "1 own done")
    }

    /// q03: `(T)(l: …)`, the second new call form.
    @Test func theTypeInParentheses() throws {
        try T0183Programs.expectRight("parenthesised", prints: "1 own 2 own 1 done")
    }

    /// q10: a metatype value and a generic function over a protocol with the initializer.
    @Test func aMetatypeValue() throws {
        try T0183Programs.expectRight("metatype-value", prints: "1 own 2 own done")
    }

    /// q11: the own initializer witnesses a requirement of a protocol of the program.
    @Test func aProtocolWitness() throws {
        try T0183Programs.expectRight("protocol-witness", prints: "1 own done")
    }

    /// q07: the entry's labels plus one more, defaulted, of a more specific type.
    @Test func aDefaultedParameterOfAMoreSpecificType() throws {
        try T0183Programs.expectRight("defaulted-specific", prints: "1 own done")
    }

    /// x20: an entry label and a defaulted label of its own, an Optional parameter, implicit `.init`.
    @Test func anEntryLabelAndADefaultedLabelOfItsOwn() throws {
        try T0183Programs.expectRight("own-defaulted-label", prints: "1 own 2 own 3 own done")
    }

    /// x17: `ModelContainer`: `convenience init(for:) throws` beside the framework's variadic one, a twin that
    /// delegates to another twin, `Schema`.
    @Test func modelContainerAndSchema() throws {
        try T0183Programs.expectRight("model-container", prints: "1 own 2 own 3 own2 own 4 5 own done")
    }

    // MARK: Through an alias

    /// a1: `T(l:)`, `Alias(l:)`, `T.init(l:)`, `Self(l:)` with the extension on the alias.
    @Test func throughAnAliasInTheSameFile() throws {
        try T0183Programs.expectRight("alias-same-file", prints: "1 own 2 own 3 own 4 own done")
    }

    /// a2: the alias, the extension and the calls in three files.
    @Test func throughAnAliasInThreeFiles() throws {
        try T0183Programs.expectRight("alias-three-files", prints: "1 own 2 own done")
    }

    @Test func throughAnAliasInThreeFilesWithoutTheFacts() throws {
        try T0183Programs.expectRight("alias-three-files", ["--no-target-facts"], prints: "1 own 2 own done")
    }

    /// s3: the alias nested in a type of the program declared in another file.
    @Test func throughANestedAliasOfAnotherFile() throws {
        try T0183Programs.expectRight("alias-nested-other-file", prints: "1 own done")
    }

    @Test func throughANestedAliasOfAnotherFileWithoutTheFacts() throws {
        try T0183Programs.expectRight("alias-nested-other-file", ["--no-target-facts"], prints: "1 own done")
    }

    // MARK: In a protocol extension, the library type conforms

    /// pe2: `init(for: Item.Type)` in a protocol extension beside the framework's variadic `init(for:...)`;
    /// `T(for:)`, `T.init(for:)`, implicit `.init(for:)`, generic.
    @Test func inAProtocolExtensionWithAConformance() throws {
        try T0183Programs.expectRight("protocol-extension", prints: "1 own 2 own 3 own 4 own done")
    }

    /// pe4: the protocol and its extension, the conformance and the calls in three files.
    @Test func inAProtocolExtensionInThreeFiles() throws {
        try T0183Programs.expectRight("protocol-extension-three-files", prints: "1 own 2 own 3 own done")
    }

    @Test func inAProtocolExtensionInThreeFilesWithoutTheFacts() throws {
        try T0183Programs.expectRight("protocol-extension-three-files", ["--no-target-facts"], prints: "1 own 2 own 3 own done")
    }

    // MARK: Review 29: silent under the refusal rule, because it had to recognise what is extended

    /// h02: an extension of a library protocol constrained to a protocol of the program the type conforms to.
    @Test func review29_aConstrainedExtensionOfALibraryProtocol() throws {
        try T0183Programs.expectRight("review29-h02-constrained-library-protocol", prints: "1 own 2 own 3 own done")
    }

    /// h03: the conformance written on a protocol alias.
    @Test func review29_aProtocolAlias() throws {
        try T0183Programs.expectRight("review29-h03-protocol-alias", prints: "1 own 2 own 3 own done")
    }

    /// h04: the conformance through a protocol composition alias.
    @Test func review29_aCompositionAlias() throws {
        try T0183Programs.expectRight("review29-h04-composition-alias", prints: "1 own 2 own 3 own done")
    }

    /// h05: nested protocols, the inheritance written unqualified inside the namespace.
    @Test func review29_nestedProtocols() throws {
        try T0183Programs.expectRight("review29-h05-nested-protocols", prints: "1 own 2 own 3 own done")
    }

    /// h07: the extension through an alias inherited from a superclass.
    @Test func review29_anAliasInheritedFromASuperclass() throws {
        try T0183Programs.expectRight("review29-h07-inherited-alias", prints: "1 own 2 own 3 own done")
    }

    /// h10: the alias written with parentheses.
    @Test func review29_anAliasWrittenWithParentheses() throws {
        try T0183Programs.expectRight("review29-h10-parenthesised-alias", prints: "1 own 2 own 3 own done")
    }

    /// h11: a generic alias.
    @Test func review29_aGenericAlias() throws {
        try T0183Programs.expectRight("review29-h11-generic-alias", prints: "1 own 2 own 3 own done")
    }
}

@Suite(.serialized) struct T0183_3_MeaningOwnTypes {

    // MARK: Types of the program (review 28, F3: nothing here touches a library type's initializer)

    /// q04: `struct Box { init(for n: Int) }`, the initializer in the type's BODY (no twin), called by an
    /// implicit `.init(for:)`. Refused at c5959250.
    @Test func anOwnTypeWithTheInitializerInItsBodyCalledImplicitly() throws {
        try T0183Programs.expectRight("own-type-body-implicit", prints: "3 2")
    }

    /// x07: `extension Box { init(for:) }` (a twin on a type of the program) with thirteen call forms: bare,
    /// `.init`, implicit, `Box.self.init`, a metatype value, a reference passed to `map`, `Self(…)`,
    /// `Self.init`, generic through a protocol, delegation, a stored reference, `Box?`.
    @Test func anOwnTypeWithTheInitializerInAnExtensionAndEveryCallForm() throws {
        try T0183Programs.expectRight(
            "own-type-extension-every-form",
            prints: "box 1 box 2 box 3 box 4 box 5 box 6 box 7 [6, 7] box 8 box 9 box 10 box 22 box 12 box 13 done")
    }

    /// x19: a body initializer called implicitly, beside an extension initializer of the library type with
    /// the same label.
    @Test func anOwnBodyInitializerBesideAnExtensionInitializerOfTheLibraryType() throws {
        try T0183Programs.expectRight("own-type-body-beside-extension", prints: "1 box 2 own 3 own 4 own 5 own done")
    }

    // MARK: Shapes of the twin the compiler has to accept

    /// x11: `init?`, `init!`, `throws`, `async`.
    @Test func failableThrowingAndAsyncInitializers() throws {
        try T0183Programs.expectRight(
            "failable-throwing-async", prints: "1 own? true 2 own throws caught 3 4 own? true 5 own! 6 done")
    }

    /// x14: `inout`, `@autoclosure` (also throwing, with `rethrows`), `@escaping` with a default, `_` with a
    /// default, an unnamed `_`, one name only.
    @Test func parametersOfEveryKind() throws {
        try T0183Programs.expectRight(
            "parameters", prints: "box 24 box 27 box 26 own 5 true 3 5 own 6 true 6 7 own 7 false 3 5 7 done")
    }

    /// x15: an actor's extension, a class with a subclass, an enum, `@MainActor`, `nonisolated`, `public`,
    /// `@inline(__always)`.
    @Test func attributesAndIsolation() throws {
        try T0183Programs.expectRight(
            "attributes-isolation", prints: "actor base base enum enum main plain nonisolated own own done")
    }

    /// x12: a `@Model` class with an initializer in its extension and one in its body, both with an entry label.
    @Test func aModelClass() throws {
        try T0183Programs.expectRight("model-class", prints: "ext 1 ext 2 ext 3 104 ext [5] done")
    }

    // MARK: The declarations and the calls in several files

    /// x13: two extensions of the type in two other files (one through an alias), the calls in `main`.
    @Test func twoExtensionsInTwoOtherFiles() throws {
        try T0183Programs.expectRight("two-extensions-two-files", prints: "1 ownA 2 ownB ownA 3 ownA 4 ownB ownA 5 done")
    }

    @Test func twoExtensionsInTwoOtherFilesWithoutTheFacts() throws {
        try T0183Programs.expectRight(
            "two-extensions-two-files", ["--no-target-facts"], prints: "1 ownA 2 ownB ownA 3 ownA 4 ownB ownA 5 done")
    }

    // MARK: Loud

    /// x04 (D-0139 point 3): an own VARIADIC parameter cannot be forwarded. `to-hybrid` succeeds and the
    /// compiler stops at the `#error` in the twin's place, reported at the declaration's `.gikh` line (7).
    /// The one program that is right at c5959250 and loud now; accepted.
    @Test func anOwnVariadicParameterIsAnErrorAtTheDeclarationsLine() throws {
        let outcome = try T0183Programs.run("loud-own-variadic", english: "1 own 2 2 own 1 done")
        guard case .refused("swiftc", let errors) = outcome else {
            Issue.record("expected the compiler to refuse: \(outcome)")
            return
        }
        #expect(errors.contains("main.gikh:7:"), "\(errors)")
        #expect(
            errors.contains("error: gikh: this initializer has a variadic parameter and an argument label of a variadic initializer of the library"),
            "\(errors)")
        #expect(errors.contains("give it another label or make it a static factory"), "\(errors)")
        // The only error of the program.
        #expect(errors.split(separator: "\n").filter { $0.contains(": error: ") }.count == 1, "\(errors)")
    }

    /// x05: an own `init(for: Other.Type)` that is not applicable; the English reaches the framework's variadic
    /// initializer in forms rule B does not recognise. No Yiddish-labelled candidate fits: a compile error
    /// (loud at c5959250 too, by the rejected label).
    @Test func noApplicableInitializerIsACompileError() throws {
        let outcome = try T0183Programs.run("loud-not-applicable", english: "1 2 3 4 5 own done")
        guard case .refused("swiftc", let errors) = outcome else {
            Issue.record("expected the compiler to refuse: \(outcome)")
            return
        }
        #expect(!errors.contains("gikh_writeTheTypeNameBeforeInit"), "\(errors)")
    }
}
