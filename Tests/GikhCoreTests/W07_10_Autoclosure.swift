// Task 0106, H2 (evidence/W07/review-3.md; D-0061 item 2, D-0062 item 4): a last parameter that is an
// `@autoclosure` is not a trailing closure. "Can be called without writing a Yiddish label" counts the last
// parameter as a trailing closure only when it has a function type that is not an autoclosure (a call cannot
// pass a closure literal to an autoclosure: `Table(1) { 0 }` is "add () to forward '@autoclosure' parameter").
// An autoclosure parameter with a default value is still reachable through the default. The real case is
// `Dictionary.subscript(_:default:)`, whose wrapper carries `@_disfavoredOverload` without needing it.
//
// The rule as in W07_9_Mirror: with = the attribute leads the declaration line, once; without = nowhere in the
// block. Fixture: Tests/Fixtures/W07/t0106/autoclosure/ (real swiftc 6.4.2 interface of Kit.swift beside it).

import Testing
import GikhCore

@Suite struct W07_10_Autoclosure {

    struct Case: Sendable, CustomTestStringConvertible {
        let why: String
        let marker: String
        let with: Bool
        var testDescription: String { "\(with ? "with" : "without"): \(why)" }
    }

    static let cases: [Case] = [
        Case(why: "a subscript whose last parameter is an autoclosure (fails today)",
             marker: "subscript(_ key: Swift::Int, געוויינטלעך value: @autoclosure () -> Swift::Int)", with: false),
        Case(why: "an initializer whose only parameter is an autoclosure (fails today)",
             marker: "init(ווערט value: @autoclosure () -> Swift::Int)", with: false),
        Case(why: "an escaping autoclosure last, after an unlabelled parameter (fails today)",
             marker: "init(_ a: Swift::Int, מאך make: @autoclosure @escaping () -> Swift::Int)", with: false),
        Case(why: "an autoclosure with a default: reachable by the default",
             marker: "init(_ a: Swift::Int, _ b: Swift::Int, רעזערוו fallback: @autoclosure () -> Swift::Int = 0)", with: true),
        Case(why: "a subscript whose last parameter is an ordinary closure",
             marker: "subscript(_ key: Swift::Int, רעזערוו value: () -> Swift::Int)", with: true),
        Case(why: "an initializer whose only parameter is an ordinary closure",
             marker: "init(אינהאלט content: () -> Swift::Int)", with: true),
    ]

    static func text() throws -> String {
        try W07Review.wrapper(try W07T0106.generate("autoclosure")).text
    }

    @Test(arguments: cases)
    func anAutoclosureIsNotATrailingClosure(_ c: Case) throws {
        let found = W07Review.declarationBlocks(try Self.text())
            .filter { W07Review.count(c.marker, in: W07Review.withoutDisfavored($0)) > 0 }
        #expect(found.count == 1, "\(c.why): \(found.count) wrappers for \(fp(c.marker))")
        guard let block = found.first else { return }
        let lines = block.split(separator: "\n").map(String.init)
        guard let declaration = W07_9_Mirror.declarationLineIndex(lines) else {
            Issue.record("\(c.why): no declaration line")
            return
        }
        let leading = lines[declaration].trimmingCharacters(in: .whitespaces).hasPrefix("@_disfavoredOverload ")
        let total = W07Review.count("@_disfavoredOverload", in: block)
        if c.with {
            #expect(leading && total == 1, "\(c.why): leading \(leading), \(total) in the block")
        } else {
            #expect(total == 0, "\(c.why): \(total) attributes, expected none")
        }
    }

    @Test func theRunWritesExactlyTheSixWrappers() throws {
        let members = W07Review.declarationBlocks(try Self.text()).filter { !W07Review.isTypeAliasBlock($0) }
        #expect(members.count == Self.cases.count, "forwarding wrappers: \(members.count)")
        let disfavored = members.filter { W07Review.count("@_disfavoredOverload", in: $0) > 0 }
        #expect(disfavored.count == Self.cases.filter(\.with).count, "with the attribute: \(disfavored.count)")
    }
}
