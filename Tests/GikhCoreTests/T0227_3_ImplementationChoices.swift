// Task 0227, implementation lane: tests of the choices the implementation made beyond the locked suites T0227_1 and
// T0227_2 (report: evidence/W11/0227-impl-report.md). Not locked by this lane.
//  * dictionary 5's `library-macros:` section (BG §12.1c): what it accepts and refuses;
//  * the form check (BG §11): a macro is a wrapper form only when it names one of the five implementations;
//  * the generator (BG §7.5): its macro declarations pass the form check and add no dictionary-2 entry; the same
//    macro read from two interfaces of one group (Foundation's Swift interface and its Clang synthesis) is declared once.

import Foundation
import Testing
import GikhCore

@Suite struct T0227_3_ImplementationChoices {

    static func load(_ yaml: String) throws(BibliotekError) -> [MacroSelectorDictionary.Entry] {
        try MacroSelectorDictionary.load(SourceText(text: yaml, file: "macros-and-selectors.yaml"))
    }

    static let head = "format: 1\nmacros: []\nselectors: []\n"

    // MARK: 1. `library-macros:`

    @Test func aLibraryMacroLoadsIntoTheMacroNamespaceAndKeepsItsName() throws {
        let entries = try Self.load(
            Self.head + "library-macros:\n  - {english: State, yiddish: ״צושטאַנד, module: SwiftUI}\n"
                + "  - {english: Predicate, yiddish: ״פּרעדיקאַט, module: Foundation, arguments: english, arguments-task: \"0100\"}\n")
        #expect(entries.count == 2)
        #expect(entries.allSatisfy { $0.entry.namespace == MacroSelectorDictionary.macroNamespace && $0.keepsName })
        #expect(entries.map(\.task) == ["", "0100"])
        #expect(entries.map(\.argumentsInEnglish) == [false, true])
        #expect(entries.map(\.module) == ["SwiftUI", "Foundation"])
    }

    @Test(arguments: [
        ("  - {english: State, yiddish: ״צושטאַנד, module: SwiftUI, task: \"0098\"}", "task"),
        ("  - {english: State, yiddish: ״צושטאַנד, module: SwiftUI, arguments-task: \"0098\"}", "arguments-task"),
        ("  - {english: Predicate, yiddish: ״פּרעדיקאַט, module: Foundation, arguments: english}", "arguments-task"),
        ("  - {english: \"Query(sort:)\", yiddish: \"״אָנפֿרעג(סאָרטירן:)\", module: SwiftData}", "english"),
    ])
    func aLibraryMacroEntryIsRefused(_ line: String, _ key: String) {
        #expect(throws: BibliotekError.self, "\(key)") { try Self.load(Self.head + "library-macros:\n" + line + "\n") }
    }

    @Test func theRealDictionary5HasTheFiveAsLibraryMacrosAndNoFallbackTaskForTheirNames() {
        let library = CompiledBibliotek.macrosAndSelectors.filter(\.keepsName)
        #expect(Set(library.map(\.entry.english.text)) == ["State", "Observable", "Model", "Query", "Predicate"])
        #expect(library.filter { !$0.argumentsInEnglish }.allSatisfy { $0.task.isEmpty })
        #expect(library.filter(\.argumentsInEnglish).map(\.entry.english.text) == ["Predicate"])
        // The other macro entries are unchanged fallbacks of task 0098.
        let fallbacks = CompiledBibliotek.macrosAndSelectors.filter {
            $0.entry.namespace == MacroSelectorDictionary.macroNamespace && !$0.keepsName
        }
        #expect(fallbacks.map(\.entry.english.text) == [
            "Attribute(_:)", "main", "Query(sort:)", "Relationship(deleteRule:inverse:)", "Transient",
        ])
        #expect(fallbacks.allSatisfy { $0.task == "0098" })
    }

    // MARK: 2. The form check

    static func violations(_ declaration: String) -> [FormViolation] {
        BibliotekFormCheck.violations(in: SourceText(text: "import Kit\n" + declaration + "\n", file: "t.swift"))
    }

    @Test func aMacroNamingOneOfTheFiveImplementationsIsAWrapperForm() {
        #expect(Self.violations(
            "@attached(accessor)\npublic macro ״צושטאַנד() = #externalMacro(module: \"SwiftUIMacros\", type: \"StateMacro\")"
        ).isEmpty)
        #expect(Self.violations(
            "@freestanding(expression)\npublic macro ״פּ<each I>(_ b: (repeat each I) -> Swift::Bool) -> Kit::P<repeat each I> = "
                + "#externalMacro(module: \"FoundationMacros\", type: \"PredicateMacro\")"
        ).isEmpty)
    }

    @Test(arguments: [
        "public macro ״א() = #externalMacro(module: \"SwiftDataMacros\", type: \"AttributeMacro\")",
        "public macro ״א() = #externalMacro(module: \"KitMacros\", type: \"StateMacro\")",
        "macro ״א() = #externalMacro(module: \"SwiftUIMacros\", type: \"StateMacro\")",
    ])
    func anyOtherMacroIsATypeDeclaration(_ declaration: String) {
        #expect(Self.violations(declaration).map(\.kind) == [.typeDeclaration])
    }

    // MARK: 3. The generator

    static let fixture = GenFixture(area: "T0227")

    @Test func theGeneratedFilesPassTheFormCheckAndTheMacrosAreNoDictionary2Entry() throws {
        let generation = try Self.fixture.generate("kit")
        for file in generation.files {
            #expect(BibliotekFormCheck.violations(in: SourceText(text: file.text, file: file.path)).isEmpty, "\(file.path)")
        }
        let derived = try BibliotekDictionary.derive(
            from: generation.files.map { SourceText(text: $0.text, file: $0.path) }, config: try Self.fixture.config("kit"))
        #expect(derived.filter { $0.dictionary == .bibliotek && $0.namespace != BibliotekDictionary.moduleNamespace }.count == 8)
    }

    @Test func theSameMacroReadFromTwoInterfacesOfAGroupIsDeclaredOnce() throws {
        let config = try Self.fixture.config("kit")
        let text = try Self.fixture.text("kit/Kit.swiftinterface")
        // A second interface of the same module, printed as a Clang synthesis prints it (`Swift.Bool`), holding only
        // the macros.
        let macros = text.split(separator: "\n", omittingEmptySubsequences: false).filter { $0.contains("public macro Predicate") }
        let second = "import Swift\n" + macros.joined(separator: "\n").replacingOccurrences(of: "::", with: ".") + "\n"
        let generation = try BibliotekGenerator.generate(
            interfaces: [
                InterfaceText(module: "Kit", source: SourceText(text: text, file: "Kit.swiftinterface")),
                InterfaceText(module: "Kit", source: SourceText(text: second, file: "clang:Kit")),
            ],
            config: config,
            selection: try BibliotekSelection.load(SourceText(text: try Self.fixture.text("kit/selection.yaml"), file: "selection.yaml")),
            lexicon: try Self.fixture.lexicon(), sdkVersion: "fixture")
        let count = generation.files.map { W07Review.count("public macro \u{05F4}פּרעדיקאַט<", in: $0.text) }.reduce(0, +)
        #expect(count == 1)
    }
}
