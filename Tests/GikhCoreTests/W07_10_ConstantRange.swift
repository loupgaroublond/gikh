// Task 0106, F9 (evidence/W07/review.md; D-0056 item 8): SwiftUI's overloads that need a constant range are
// recognised by the SDK's own attribute, `@_semantics("swiftui.requires_constant_range")`, and only by it: not by
// the group's name and a first parameter of type `Range<Int>`. A declaration (initializer or function) carrying
// the attribute is unwrapped with the reason `unsupported-feature`; one without it is wrapped as any other, even
// in the group named SwiftUI with a first parameter `Range<Int>` (the real SDK has three such public
// initializers: two of the slider-tick `ForEach` and one of the table-row `ForEach`, which the name rule
// wrongly leaves unwrapped). Another `@_semantics` attribute changes nothing.
//
// Fixture: Tests/Fixtures/W07/t0106/range/ (real swiftc 6.4.2 interface of Kit.swift beside it, every case
// commented there); the group is named SwiftUI so that the name rule applies to it today.

import Testing
import GikhCore

@Suite struct W07_10_ConstantRange {

    struct Case: Sendable, CustomTestStringConvertible {
        let why: String
        let english: String
        /// The Yiddish signature, or nil when the symbol must be unwrapped as `unsupported-feature`.
        let yiddish: String?
        var testDescription: String { "\(english): \(why)" }
    }

    static let namespace = "SwiftUI.Grid"

    static let cases: [Case] = [
        Case(why: "the attribute, Range<Int> first", english: "init(_:content:)", yiddish: nil),
        Case(why: "Range<Int> first, no attribute (fails today: the name rule)", english: "init(_:row:)",
             yiddish: "(_:שורה:)"),
        Case(why: "the attribute, no Range<Int>", english: "init(count:content:)", yiddish: nil),
        Case(why: "another _semantics attribute", english: "init(count:row:)", yiddish: "(צאל:שורה:)"),
        Case(why: "the attribute on a function", english: "make(_:)", yiddish: nil),
        Case(why: "a function over Range<Int> without the attribute", english: "make(row:)", yiddish: "מאך(שורה:)"),
    ]

    @Test(arguments: cases)
    func theSDKsAttributeAloneMakesAnOverloadUnsupported(_ c: Case) throws {
        let manifest = try W07T0106.generate("range").manifest
        let entries = manifest.entries.filter {
            scalars($0.namespace.path) == scalars(Self.namespace) && scalars($0.english.text) == scalars(c.english)
        }
        let unwrapped = manifest.unwrapped.filter {
            scalars($0.namespace.path) == scalars(Self.namespace) && scalars($0.english.text) == scalars(c.english)
        }
        if let yiddish = c.yiddish {
            #expect(entries.map { fp($0.yiddish) } == [fp(try W07.sig(yiddish))], "\(c.why): entries")
            #expect(unwrapped.isEmpty, "\(c.why): unwrapped \(unwrapped.map { fp($0) })")
        } else {
            #expect(entries.isEmpty, "\(c.why): entries \(entries.map { fp($0.yiddish) })")
            #expect(
                unwrapped.map { fp($0) }
                    == [fp(try W07.unwrapped(Self.namespace, c.english, .unsupportedFeature, .unsupported))],
                "\(c.why): unwrapped \(unwrapped.map { fp($0) })")
        }
    }

    @Test func theUnattributedRangeInitializerIsWrittenAsAForwardingWrapper() throws {
        let text = try W07Review.wrapper(try W07T0106.generate("range")).text
        let marker = "init(_ data: Swift::Range<Swift::Int>, שורה row: @escaping (Swift::Int) -> Swift::Int)"
        let blocks = W07Review.declarationBlocks(text).filter { W07Review.count(marker, in: $0) > 0 }
        #expect(blocks.count == 1, "\(blocks.count) wrappers for \(fp(marker))")
        #expect(blocks.allSatisfy { W07Review.count("self.init(data, row: row)", in: $0) == 1 }, "the forwarding call")
        #expect(W07Review.count("content", in: text) == 0, "no wrapper of an attributed overload")
    }
}
