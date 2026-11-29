// Task 0105, D-0058: a static wrapper of a CLASS member forwards through the module-qualified type
// (`Kit.Gadget.shared`), because a `@_transparent` wrapper whose body reads `Self.<member>` crashes
// swift-frontend 6.4.2 when it is called; structs, enums and protocols keep `Self`. The form check
// (and so derivation) accepts both receivers and still refuses any other: another type's name, an
// instance. Fixture: Tests/Fixtures/W07/review/statics/ (real swiftc 6.4.2 interface of Kit.swift beside
// it: an open class with a static var, a static func and a `class var`, a final class, a struct, an
// enum, a protocol extension).
//
// Blocks are compared exactly after removing D-0057 item 1's `@_disfavoredOverload` (tested in
// W07_8_Disfavored), so these tests fix the receiver and nothing else.

import Testing
import GikhCore

@Suite struct W07_8_StaticReceivers {

    struct Case: Sendable, CustomTestStringConvertible {
        let name: String
        let marker: String
        let expected: String
        var testDescription: String { name }
    }

    static func staticVar(_ type: String, _ yiddish: String, _ valueType: String, _ receiver: String, _ english: String)
        -> String
    {
        "extension Kit::\(type) {\n    public static var \(yiddish): \(valueType) {\n        @_transparent get {\n"
            + "            \(receiver).\(english)\n        }\n    }\n}"
    }

    static func staticFunc(_ type: String, _ result: String, _ receiver: String) -> String {
        "extension Kit::\(type) {\n    @_transparent public static func מאך(צאל count: Swift::Int) -> \(result) {\n"
            + "        \(receiver).make(count: count)\n    }\n}"
    }

    /// Classes: the receiver is the module-qualified type.
    static let classCases: [Case] = [
        Case(name: "open class, static var", marker: "extension Kit::Gadget {\n    public static var געטיילט",
             expected: staticVar("Gadget", "געטיילט", "Kit::Gadget", "Kit.Gadget", "shared")),
        Case(name: "open class, static func", marker: "extension Kit::Gadget {\n    @_transparent public static func מאך",
             expected: staticFunc("Gadget", "Kit::Gadget", "Kit.Gadget")),
        Case(name: "open class, class var", marker: "public static var זאנע",
             expected: staticVar("Gadget", "זאנע", "Swift::Int", "Kit.Gadget", "zone")),
        Case(name: "final class, static var", marker: "extension Kit::Tool {\n    public static var געטיילט",
             expected: staticVar("Tool", "געטיילט", "Kit::Tool", "Kit.Tool", "shared")),
        Case(name: "final class, static func", marker: "extension Kit::Tool {\n    @_transparent public static func מאך",
             expected: staticFunc("Tool", "Kit::Tool", "Kit.Tool")),
    ]

    /// Structs, enums and protocol extensions: the receiver stays `Self`.
    static let selfCases: [Case] = [
        Case(name: "struct, static var", marker: "public static var ליידיק",
             expected: staticVar("Box", "ליידיק", "Kit::Box", "Self", "empty")),
        Case(name: "struct, static func", marker: "extension Kit::Box {\n    @_transparent public static func מאך",
             expected: staticFunc("Box", "Kit::Box", "Self")),
        Case(name: "enum, static var", marker: "public static var נארמאל",
             expected: staticVar("Side", "נארמאל", "Kit::Side", "Self", "standard")),
        Case(name: "enum, static func", marker: "extension Kit::Side {\n    @_transparent public static func מאך",
             expected: staticFunc("Side", "Kit::Side", "Self")),
        Case(name: "protocol extension, static var", marker: "public static var איינהייט",
             expected: staticVar("Shape", "איינהייט", "Swift::Int", "Self", "unit")),
        Case(name: "protocol extension, static func", marker: "extension Kit::Shape {\n    @_transparent public static func מאך",
             expected: staticFunc("Shape", "Swift::Int", "Self")),
    ]

    static func block(_ marker: String) throws -> String {
        let text = try W07Review.wrapper(try W07Review.generate("statics")).text
        return W07Review.withoutDisfavored(try W07Review.block(containing: marker, in: W07Review.withoutDisfavored(text)))
    }

    @Test(arguments: classCases)
    func aStaticWrapperOfAClassForwardsThroughTheModuleQualifiedType(_ c: Case) throws {
        expectScalars(try Self.block(c.marker), c.expected, c.name)
    }

    @Test(arguments: selfCases)
    func aStaticWrapperOfAStructEnumOrProtocolForwardsThroughSelf(_ c: Case) throws {
        expectScalars(try Self.block(c.marker), c.expected, c.name)
    }

    // MARK: The form check and derivation accept both receivers, and no other

    /// A one-member wrapper source: lines 1-3 header, 4 `extension Kit::<type> {`, 5 the declaration.
    static func source(_ type: String, _ member: String) -> SourceText {
        SourceText(
            text: "@_exported import Kit\nimport Swift\n\nextension Kit::\(type) {\n" + member + "\n}\n",
            file: W07Review.wrapperPath)
    }

    static func varMember(_ receiver: String) -> String {
        "    @_disfavoredOverload public static var געטיילט: Kit::Gadget {\n        @_transparent get {\n"
            + "            \(receiver)\n        }\n    }"
    }

    static func funcMember(_ receiver: String) -> String {
        "    @_disfavoredOverload @_transparent public static func מאך(צאל count: Swift::Int) -> Kit::Gadget {\n"
            + "        \(receiver)(count: count)\n    }"
    }

    @Test(arguments: ["Kit.Gadget.shared", "Self.shared"])
    func theFormCheckAndDerivationAcceptTheTypeAndSelfAsAStaticReceiver(_ receiver: String) throws {
        let source = Self.source("Gadget", Self.varMember(receiver))
        #expect(BibliotekFormCheck.violations(in: source).map { fp($0) } == [], "\(receiver)")
        let entries = try BibliotekDictionary.derive(from: [source], config: try W07Review.config("statics"))
        #expect(
            entries.map { W07.triple($0) }
                == [try W07.triple("#module", "Kit", "\u{05F4}קיט"), try W07.triple("Kit.Gadget", "shared", "געטיילט")],
            "\(receiver)")
    }

    @Test(arguments: ["Kit.Gadget.make", "Self.make"])
    func theFormCheckAcceptsTheTypeAndSelfAsAStaticFunctionsReceiver(_ callee: String) throws {
        let source = Self.source("Gadget", Self.funcMember(callee))
        #expect(BibliotekFormCheck.violations(in: source).map { fp($0) } == [], "\(callee)")
        let entries = try BibliotekDictionary.derive(from: [source], config: try W07Review.config("statics"))
        #expect(
            entries.map { W07.triple($0) }
                == [
                    try W07.triple("#module", "Kit", "\u{05F4}קיט"),
                    try W07.triple("Kit.Gadget", "make(count:)", "מאך(צאל:)"),
                ],
            "\(callee)")
    }

    /// Guards: a receiver that is neither the extended type nor `Self`.
    @Test(arguments: [
        ("another type's name", "Kit.Tool.shared"), ("an instance", "Kit.Gadget().shared"),
        ("another module's type", "Swift.Int.shared"), ("an unqualified type name", "Gadget.shared"),
    ])
    func anyOtherStaticReceiverIsStillRefused(_ what: String, _ receiver: String) throws {
        let violations = BibliotekFormCheck.violations(in: Self.source("Gadget", Self.varMember(receiver)))
        #expect(violations.count == 1, "\(what): \(violations.map { fp($0) })")
        #expect(violations.first?.kind == .notForwarding, "\(what)")
        #expect(violations.first.map { fp($0.location) } == fp(Loc(file: W07Review.wrapperPath, line: 5)), "\(what)")
    }
}
