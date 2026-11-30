// Task 0121, R1 (D-0083 item 1, withdrawing D-0081 item 5): `gikh audit` keeps an initializer's
// row when the call's first trailing closure starts on a later line than the callee (or its `)`)
// and a labelled trailing closure follows: Swift parses `Button` / `{ … }` / `label: { … }` as one
// call to `init(action:label:)`, and `label:` is English in Mode C. Brace-on-its-own-line (Allman)
// style in Mode B gives exactly this text.
// API: `AuditReport.droppingUnspelledInitializers(_:modeCTexts:)` (public since W08).
//
// The other direction: a next-line first closure that is followed by no labelled closure of the
// same call still spells no label, so the locked W08R_1 drop cases, written in this style, stay
// dropped; a `label: {` that belongs to another call (inside the closure, or in the next
// statement) does not count; neither does a labelled statement (`spacing: while …`).
//
// Occurrences as measured with `xcrun swiftc -index-file` on Swift 6.4.2 (evidence/W08/
// 0121-tests-report.md §2): a constructor occurrence, kind 22, roles 73764, at the callee's first
// scalar on the callee's line, whatever line the closure starts on.

import Foundation
import Testing
import GikhCore

private let header = T0121.header

private let nextLineCases: [T0121InitializerCase] = [
    // Kept: a labelled trailing closure of the same call follows a next-line first closure.
    T0121InitializerCase(
        label: "first closure on the next line, the label on its own later line",
        text: header + "let v = Button\n{\n    print(\"a\")\n}\nlabel: { Text(\"x\") }\n",
        line: 2, at: "Button", initializer: "init(action:label:)", roles: 73764, kept: true),
    T0121InitializerCase(
        label: "first closure on the next line, the label after its closing brace",
        text: header + "let v = Button\n{ print(\"b\") } label: { Text(\"y\") }\n",
        line: 2, at: "Button", initializer: "init(action:label:)", roles: 73764, kept: true),
    T0121InitializerCase(
        label: "a line comment after the callee, first closure on the next line",
        text: header + "let v = Button // c\n{\n}\nlabel: {\n}\n",
        line: 2, at: "Button", initializer: "init(action:label:)", roles: 73764, kept: true),
    T0121InitializerCase(
        label: "a block comment over the line end before the first closure",
        text: header + "let v = Button /* a\n b */\n{ }\nlabel: { Text(\"z\") }\n",
        line: 2, at: "Button", initializer: "init(action:label:)", roles: 73764, kept: true),
    T0121InitializerCase(
        // Swift warns ("separated from its callee by multiple newlines") but it is still the call.
        label: "a blank line before the first closure",
        text: header + "let v = Button\n\n{ }\nlabel: { }\n",
        line: 2, at: "Button", initializer: "init(action:label:)", roles: 73764, kept: true),
    T0121InitializerCase(
        label: "after an argument list, first closure on the next line",
        text: header + "let m = Menu(\"t\")\n{ Text(\"a\") }\nprimaryAction: { }\n",
        line: 2, at: "Menu", initializer: "init(_:content:primaryAction:)", roles: 73764, kept: true),
    T0121InitializerCase(
        label: "Allman style throughout: every brace on its own line, two labelled closures",
        text: header + "let m = Menu\n{\n    Text(\"a\")\n}\nlabel:\n{\n    Text(\"b\")\n}\nprimaryAction: { }\n",
        line: 2, at: "Menu", initializer: "init(content:label:primaryAction:)", roles: 73764, kept: true),
    T0121InitializerCase(
        label: "generic arguments, first closure on the next line",
        text: header + "let v = Button<Text>\n{ }\nlabel: { Text(\"g\") }\n",
        line: 2, at: "Button", initializer: "init(action:label:)", roles: 73764, kept: true),
    // Dropped: the locked drop cases in the same style, and labels that belong to other calls.
    T0121InitializerCase(
        label: "next-line unlabelled closure only",
        text: header + "let n = HStack\n{\n    Text(\"c\")\n}\n",
        line: 2, at: "HStack", initializer: "init(alignment:spacing:content:)", roles: 73764, kept: false),
    T0121InitializerCase(
        label: "next-line unlabelled closure, then a modifier",
        text: header + "let o = VStack\n{\n    Text(\"c\")\n}\n.padding()\n",
        line: 2, at: "VStack", initializer: "init(alignment:spacing:content:)", roles: 73764, kept: false),
    T0121InitializerCase(
        label: "next-line closure, the label spelled only by the next statement's argument",
        text: header + "let q = HStack\n{ Text(\"c\") }\nlet r = f(spacing: 2)\n",
        line: 2, at: "HStack", initializer: "init(alignment:spacing:content:)", roles: 73764, kept: false),
    T0121InitializerCase(
        label: "next-line closure, the label spelled by the next statement's labelled trailing closure",
        text: header + "let n = HStack\n{\n    Text(\"c\")\n}\nlet g = f { } content: { }\n",
        line: 2, at: "HStack", initializer: "init(alignment:spacing:content:)", roles: 73764, kept: false),
    T0121InitializerCase(
        label: "next-line closure holding another call's labelled trailing closure",
        text: header + "let p = VStack\n{\n    f { } content: { }\n}\n",
        line: 2, at: "VStack", initializer: "init(alignment:spacing:content:)", roles: 73764, kept: false),
    T0121InitializerCase(
        label: "next-line closure, then a labelled statement with the init's label",
        text: header + "let s = HStack\n{ Text(\"c\") }\nspacing: while true { break }\n",
        line: 2, at: "HStack", initializer: "init(alignment:spacing:content:)", roles: 73764, kept: false),
]

@Suite struct T0121_1_AuditNextLineClosure {

    @Test(arguments: nextLineCases)
    func aNextLineFirstClosureKeepsTheRowExactlyWhenALabelledClosureFollows(_ testCase: T0121InitializerCase) throws {
        try testCase.check()
    }

    /// The cases in one file, each after the other: a next-line closure is not taken from the
    /// previous statement, and no call's scan runs into the next one.
    @Test func theDecisionsHoldWithAllCallsInOneFile() throws {
        try T0121InitializerCase.checkInOneFile(nextLineCases)
    }

    /// A dropped next-line call directly before a kept one: the dropped call's scan must not
    /// reach the following call's `label:`, and the kept call is still kept. The first
    /// occurrence's name is made up (`label` among its labels) so that reaching the next call's
    /// `label: { }` would keep it.
    @Test func aDroppedCallBeforeAKeptCallStaysDropped() throws {
        let text = header + "let n = HStack\n{ Text(\"c\") }\nlet v = Button\n{ }\nlabel: { }\n"
        let hstack = IndexOccurrence(
            module: "App", file: T0121InitializerCase.file, line: 2, column: 9, roles: IndexRoles(rawValue: 73764),
            kind: 22, subkind: 0, name: "init(alignment:spacing:label:)", usr: "s:fixtureH", relations: [])
        let button = IndexOccurrence(
            module: "App", file: T0121InitializerCase.file, line: 4, column: 9, roles: IndexRoles(rawValue: 73764),
            kind: 22, subkind: 0, name: "init(action:label:)", usr: "s:fixtureB", relations: [])
        let result = AuditReport.droppingUnspelledInitializers(
            [hstack, button], modeCTexts: [T0121InitializerCase.file: text])
        #expect(result == [button], "\(result.map(\.name))")
    }
}
