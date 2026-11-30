// Task 0108, D-0061 item 2 (replaces D-0057 item 1): a wrapper is declared `@_disfavoredOverload` exactly
// when (a) its original is, or (b) an English call could reach it: it has the original's base name (an
// initializer or a subscript; a function or property always has a Yiddish base name) and it can be called
// without writing a Yiddish label. Otherwise it carries no such attribute. An original that is disfavored
// AND reachable without a Yiddish label is not wrapped (`unsupported-feature`); every other disfavored
// original is wrapped again. Type aliases never carry the attribute. Where present, the attribute leads the
// declaration line (D-0059 item 1). Fixture: Tests/Fixtures/W07/review2/mirror/ (real swiftc 6.4.2
// interface of Kit.swift beside it, every case commented there).
//
// "Can be called without writing a Yiddish label", the rule tested (from the generator's parameter model:
// a parameter has an English label, a Yiddish label, an internal name and maybe a default value): every
// parameter whose Yiddish label differs from its English label (that is, every labelled parameter except
// `_` and the labels that stay English, `wrappedValue`) either has a default value, or is the LAST parameter
// and has a function type (a trailing closure). Unlabelled `_` parameters are written the same in both
// languages and do not count. This is the class of the first review's `scan/amb.py` (87 initializers).

import Testing
import GikhCore

@Suite struct W07_9_Mirror {

    enum Expect: String, Sendable { case with, without, absent }

    struct Case: Sendable, CustomTestStringConvertible {
        let why: String
        let marker: String
        let expect: Expect
        var testDescription: String { "\(expect.rawValue): \(why)" }
    }

    static let cases: [Case] = [
        // (a) the original is disfavored; it needs a Yiddish label.
        Case(why: "disfavored original, labelled init", marker: "init<S>(נאמען name: S)", expect: .with),
        Case(why: "disfavored original, function", marker: "func מאך(טעקסט text", expect: .with),
        Case(why: "disfavored original, property", marker: "var צעטל:", expect: .with),
        // The disfavored overload that a trailing-closure call reaches without a label: not wrapped.
        Case(why: "disfavored original, reachable by a trailing closure", marker: "init<S>(_ title: S, טואונג action",
             expect: .absent),
        // (b) not disfavored, reachable without a Yiddish label.
        Case(why: "unlabelled first parameter and a trailing closure", marker: "init(_ text: Swift::String, טואונג action",
             expect: .with),
        Case(why: "a labelled parameter with a default", marker: "init(ווערט value: Swift::Int = 0)", expect: .with),
        Case(why: "a trailing closure only", marker: "init(אינהאלט content: () -> Swift::Int) {", expect: .with),
        Case(why: "unlabelled parameters and a defaulted labelled one",
             marker: "init(_ a: Swift::Int, _ b: Swift::Int = 0, צעטל label: Swift::Int = 1)", expect: .with),
        Case(why: "a subscript whose labelled parameter has a default", marker: "subscript(_ i: Swift::Int, ווערט d",
             expect: .with),
        // A function-typed parameter before another one (review 15: in `() -> T` the `>` closes no bracket).
        Case(why: "an unlabelled closure first, then a defaulted labelled parameter",
             marker: "init(_ f: () -> Swift::Int, ווערט value: Swift::Int = 1)", expect: .with),
        Case(why: "the last parameter, a function that returns a function", marker: "init(מאך make: () -> () -> Swift::Int)",
             expect: .with),
        Case(why: "a property-wrapper init whose only Yiddish label has a default (wrappedValue stays English)",
             marker: "מאסשטאב scale: Swift::Int = 1)", expect: .with),
        // Not disfavored, needs a Yiddish label.
        Case(why: "a required labelled parameter", marker: "init(צאל count: Swift::Int) {", expect: .without),
        Case(why: "a twin of a disfavored init, with a second label", marker: "init(נאמען name: Swift::String, צאל count",
             expect: .without),
        Case(why: "unlabelled first parameter, required labelled one", marker: "init(_ a: Swift::Int, צעטל label: Swift::Int) {",
             expect: .without),
        Case(why: "a closure that is not the last parameter", marker: "init(אינהאלט content: () -> Swift::Int, צעטל label",
             expect: .without),
        Case(why: "a labelled closure first, then a required labelled parameter",
             marker: "init(פארוואנדלונג transform: (Swift::Int) -> Swift::Int, ווערט value", expect: .without),
        Case(why: "a labelled subscript", marker: "subscript(שפאלט i", expect: .without),
        Case(why: "a property-wrapper init with a required Yiddish label", marker: "מאסשטאב scale: Swift::Int, נאמען name",
             expect: .without),
        // A Yiddish base name: functions, properties, enum cases.
        Case(why: "an instance function", marker: "    @_transparent public func מאך(ווערט value", expect: .without),
        Case(why: "a static function", marker: "static func מאך(צאל count", expect: .without),
        Case(why: "a top-level function", marker: "public func מאך(ווערט value: Swift::Int) -> Swift::Int {\n    Kit::make",
             expect: .without),
        Case(why: "a property", marker: "var גרייס:", expect: .without),
        Case(why: "an enum case with a payload", marker: "static func אייגן(", expect: .without),
        Case(why: "an enum case without a payload", marker: "static var פארנט:", expect: .without),
    ]

    /// The member's declaration line: the first line with `public` followed (after modifiers) by `func`,
    /// `init`, `subscript` or `var` (generic initializers included).
    static func declarationLineIndex(_ lines: [String]) -> Int? {
        lines.firstIndex { line in
            guard let range = line.range(of: "public ") else { return false }
            let rest = line[range.upperBound...]
            return rest.contains("func ") || rest.contains("init(") || rest.contains("init<") || rest.contains("init?(")
                || rest.contains("var ") || rest.contains("subscript(") || rest.contains("subscript<")
        }
    }

    static func text() throws -> String {
        try W07Review.wrapper(try W07Review2.generate("mirror")).text
    }

    /// The blocks whose text, with the attribute removed, contains `marker`.
    static func blocks(_ marker: String, in text: String) -> [String] {
        W07Review.declarationBlocks(text).filter { W07Review.count(marker, in: W07Review.withoutDisfavored($0)) > 0 }
    }

    @Test(arguments: cases)
    func theAttributeMirrorsTheOriginalAndReachability(_ c: Case) throws {
        let found = Self.blocks(c.marker, in: try Self.text())
        switch c.expect {
        case .absent:
            #expect(found.isEmpty, "\(c.why): expected no wrapper, found \(found.count)")
        case .with, .without:
            #expect(found.count == 1, "\(c.why): \(found.count) wrappers for \(fp(c.marker))")
            guard let block = found.first else { return }
            let lines = block.split(separator: "\n").map(String.init)
            guard let declaration = Self.declarationLineIndex(lines) else {
                Issue.record("\(c.why): no declaration line")
                return
            }
            let leading = lines[declaration].trimmingCharacters(in: .whitespaces).hasPrefix("@_disfavoredOverload ")
            let total = W07Review.count("@_disfavoredOverload", in: block)
            if c.expect == .with {
                #expect(leading && total == 1, "\(c.why): leading \(leading), \(total) in the block")
            } else {
                #expect(total == 0, "\(c.why): \(total) attributes, expected none")
            }
        }
    }

    @Test func theRunWritesExactlyTheExpectedWrappers() throws {
        let text = try Self.text()
        let members = W07Review.declarationBlocks(text).filter { !W07Review.isTypeAliasBlock($0) }
        let present = Self.cases.filter { $0.expect != .absent }
        #expect(members.count == present.count, "forwarding wrappers: \(members.count), expected \(present.count)")
        let disfavored = members.filter { W07Review.count("@_disfavoredOverload", in: $0) > 0 }
        #expect(disfavored.count == Self.cases.filter { $0.expect == .with }.count, "with the attribute: \(disfavored.count)")
    }

    @Test func typeAliasesNeverCarryTheAttribute() throws {
        let text = try Self.text()
        let aliases = W07Review.declarationBlocks(text).filter(W07Review.isTypeAliasBlock)
        #expect(aliases.count == 4, "type aliases: \(aliases.count)")
        for block in aliases + W07Review.headerBlocks(text) {
            #expect(W07Review.count("_disfavoredOverload", in: block) == 0, "\(fp(block))")
        }
    }

    @Test func disfavoredOriginalsAreWrappedUnlessReachableWithoutALabel() throws {
        let manifest = try W07Review2.generate("mirror").manifest
        #expect(
            manifest.unwrapped.map { fp($0) } == [fp(try W07.unwrapped("Kit.Box", "init()", .noRenameNeeded, nil))],
            "unwrapped: \(manifest.unwrapped.map { fp($0) })")
        for (namespace, english, yiddish) in [
            ("Kit.Box", "init(name:)", "(נאמען:)"), ("Kit.Box", "make(text:)", "מאך(טעקסט:)"), ("Kit.Box", "label", "צעטל"),
            ("Kit.Box", "init(_:action:)", "(_:טואונג:)"),
        ] {
            let hit = manifest.entries.filter {
                scalars($0.namespace.path) == scalars(namespace) && scalars($0.english.text) == scalars(english)
            }
            #expect(hit.map { fp($0.yiddish) } == [fp(try W07.sig(yiddish))], "\(namespace) \(english)")
        }
    }
}
