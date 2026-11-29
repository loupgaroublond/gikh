// W07.1 (forms): ביבליאטעק sources contain only imports, `public typealias` and forwarding members.
// Plan: docs/w07-test-plan.md section 3.1 ("Form check"). Fixtures: Tests/Fixtures/W07/expected/,
// forms-bad.swift.

import Testing
import GikhCore

@Suite struct W07_1_Forms {

    @Test func theExpectedWrapperAndUmbrellaHaveNoViolation() throws {
        let wrapper = SourceText(text: try W07.expectedWrapper(), file: W07.wrapperPath)
        let umbrella = SourceText(text: try W07.expectedUmbrella(), file: W07.umbrellaPath)
        #expect(BibliotekFormCheck.violations(in: wrapper).map { fp($0) } == [], "wrapper")
        #expect(BibliotekFormCheck.violations(in: umbrella).map { fp($0) } == [], "umbrella")
    }

    @Test func thePileExpectedFilesHaveNoViolation() throws {
        let wrapper = SourceText(text: try W07.pileExpectedWrapper(), file: W07.pileWrapperPath)
        let umbrella = SourceText(text: try W07.pileExpectedUmbrella(), file: W07.umbrellaPath)
        #expect(BibliotekFormCheck.violations(in: wrapper).map { fp($0) } == [], "pile wrapper")
        #expect(BibliotekFormCheck.violations(in: umbrella).map { fp($0) } == [], "pile umbrella")
    }

    @Test func everyGeneratedFileOfTheStandardRunHasNoViolation() throws {
        let generation = try W07.generate()
        #expect(!generation.files.isEmpty)
        for file in generation.files {
            let violations = BibliotekFormCheck.violations(in: SourceText(text: file.text, file: file.path))
            #expect(violations.map { fp($0) } == [], "\(fp(file.path))")
        }
    }

    @Test func theBadFixtureGivesOneViolationOfEachKindInOrder() throws {
        let source = SourceText(text: try W07.text("forms-bad.swift"), file: "forms-bad.swift")
        let rows: [(FormViolation.Kind, Int, String)] = [
            (.typeDeclaration, 4, "public struct \u{05F4}קעסטל {}"),
            (.typeDeclaration, 6, "public class \u{05F4}קראם {}"),
            (.typeDeclaration, 8, "public enum \u{05F4}זייט {}"),
            (.typeDeclaration, 10, "public actor \u{05F4}אקטיאר {}"),
            (.typeDeclaration, 12, "public protocol \u{05F4}פארעם {}"),
            (.storage, 15, "public var ווערט2: Int = 0"),
            (.notForwarding, 19, "@_transparent public func צאל() -> Swift::Int {"),
            (.notForwarding, 26, "public func באשרייב() -> Swift::Int {"),
            (.other, 31, "#if DEBUG"),
            (.other, 35, "func לאד() {}"),
        ]
        let expected = rows.map {
            FormViolation(kind: $0.0, location: Loc(file: "forms-bad.swift", line: $0.1), excerpt: $0.2)
        }
        let violations = BibliotekFormCheck.violations(in: source)
        #expect(violations.map { fp($0) } == expected.map { fp($0) })
    }

    struct OneDeclarationCase: Sendable, CustomTestStringConvertible {
        let declaration: String
        let kind: FormViolation.Kind
        var testDescription: String { "\(kind.rawValue): \(declaration)" }
    }

    static let oneDeclarationCases: [OneDeclarationCase] = [
        OneDeclarationCase(declaration: "struct S {}", kind: .typeDeclaration),
        OneDeclarationCase(
            declaration: "public macro M() = #externalMacro(module: \"A\", type: \"B\")", kind: .typeDeclaration),
        OneDeclarationCase(
            declaration: "extension Kit::Box { @_transparent public func א() -> Swift::Int { 1 } }",
            kind: .notForwarding),
        OneDeclarationCase(declaration: "public let א = 1", kind: .storage),
    ]

    @Test(arguments: oneDeclarationCases)
    func aSingleForbiddenDeclarationGivesExactlyOneViolationOfItsKind(_ c: OneDeclarationCase) {
        let source = SourceText(text: "import Kit\n" + c.declaration + "\n", file: "t.swift")
        let violations = BibliotekFormCheck.violations(in: source)
        #expect(violations.count == 1, "\(violations.map { fp($0) })")
        guard let v = violations.first else { return }
        #expect(v.kind == c.kind, "kind \(v.kind.rawValue)")
        #expect(fp(v.location) == fp(Loc(file: "t.swift", line: 2)), "location \(fp(v.location))")
    }
}
