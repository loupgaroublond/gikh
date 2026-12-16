// Task 0105, D-0057 item 3: a wrapper is as mutable as its original. An original assignable through
// `set`, `_modify`, `yielding mutate` (the form Swift 6.4.2 prints for a `modify` coroutine, inside
// `#if $CoroutineAccessors`) or `unsafeMutableAddress` gets a wrapper with `get` and `set`
// forwarding (`nonmutating set` when the original's mutable accessor is nonmutating); a get-only
// original stays get-only. Fixture: Tests/Fixtures/W07/review/mutable/ (Kit.swiftinterface and
// Kit-coroutine.swiftinterface are real swiftc output of Kit.swift and Cell.swift beside them).
//
// Each block is compared exactly, after removing D-0057 item 1's `@_disfavoredOverload` (tested on
// its own in W07_8_Disfavored), so these tests fix the accessors and not that attribute's place.

import Testing
import GikhCore

@Suite struct W07_8_Mutability {

    struct Case: Sendable, CustomTestStringConvertible {
        let name: String
        let marker: String
        let expected: String
        var testDescription: String { name }
    }

    static func property(_ type: String, _ yiddish: String, _ english: String, set: String?) -> String {
        var text = "extension Kit::\(type) {\n    public var \(yiddish): Swift::Int {\n"
        text += "        @_transparent get {\n            self.\(english)\n        }\n"
        if let set {
            text += "        @_transparent \(set) {\n            self.\(english) = newValue\n        }\n"
            text += "        @_transparent \(modify(set)) {\n            yield &self.\(english)\n        }\n"
        }
        return text + "    }\n}"
    }

    /// Task 0158 (D-0132 item 6): `_modify` after `set`, `nonmutating` exactly when `set` has it.
    static func modify(_ set: String) -> String { set.hasPrefix("nonmutating ") ? "nonmutating _modify" : "_modify" }

    static func subscriptBlock(_ type: String, _ yiddishLabel: String, _ label: String, set: String?) -> String {
        var text = "extension Kit::\(type) {\n    public subscript(\(yiddishLabel) i: Swift::Int) -> Swift::Int {\n"
        text += "        @_transparent get {\n            self[\(label): i]\n        }\n"
        if let set {
            text += "        @_transparent \(set) {\n            self[\(label): i] = newValue\n        }\n"
            text += "        @_transparent \(modify(set)) {\n            yield &self[\(label): i]\n        }\n"
        }
        return text + "    }\n}"
    }

    /// Originals mutable through something other than `set`: these lose their setter today.
    static let mutableCases: [Case] = [
        Case(name: "var { get _modify }", marker: "var געענדערט:",
             expected: property("Box", "געענדערט", "modified", set: "set")),
        Case(name: "subscript { get _modify }", marker: "subscript(זאך i",
             expected: subscriptBlock("Box", "זאך", "item", set: "set")),
        Case(name: "var { get yielding mutate }", marker: "var געביטן:",
             expected: property("Cell", "געביטן", "changed", set: "set")),
        Case(name: "var { unsafeAddress nonmutating unsafeMutableAddress }", marker: "var געטייטלט:",
             expected: property("Pointer", "געטייטלט", "pointee", set: "nonmutating set")),
        Case(name: "subscript { unsafeAddress nonmutating unsafeMutableAddress }", marker: "subscript(ביי i",
             expected: subscriptBlock("Pointer", "ביי", "at", set: "nonmutating set")),
    ]

    /// Guards: `set`, a stored `var`, and get-only originals.
    static let guardCases: [Case] = [
        Case(name: "var { get set }", marker: "var גערעכנט:", expected: property("Box", "גערעכנט", "computed", set: "set")),
        Case(name: "stored var", marker: "var גלאט:", expected: property("Box", "גלאט", "plain", set: "set")),
        Case(name: "subscript { get set }", marker: "subscript(שפאלט i",
             expected: subscriptBlock("Box", "שפאלט", "slot", set: "set")),
        Case(name: "var { get }", marker: "var לייען\u{05BE}נאר:",
             expected: property("Box", "לייען\u{05BE}נאר", "readOnly", set: nil)),
        Case(name: "subscript { get }", marker: "subscript(ווערט i",
             expected: subscriptBlock("Box", "ווערט", "value", set: nil)),
    ]

    @Test(arguments: mutableCases)
    func anOriginalMutableThroughAnotherAccessorGetsAForwardingSetter(_ c: Case) throws {
        let text = try W07Review.wrapper(try W07Review.generate("mutable")).text
        let block = try W07Review.block(containing: c.marker, in: text)
        expectScalars(W07Review.withoutDisfavored(block), c.expected, c.name)
    }

    @Test(arguments: guardCases)
    func setAndGetOnlyOriginalsKeepTheirAccessors(_ c: Case) throws {
        let text = try W07Review.wrapper(try W07Review.generate("mutable")).text
        let block = try W07Review.block(containing: c.marker, in: text)
        expectScalars(W07Review.withoutDisfavored(block), c.expected, c.name)
    }
}
