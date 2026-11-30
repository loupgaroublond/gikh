// Task 0116, F1 (D-0072 item 2, narrowing D-0068 item 7): `gikh audit` drops an initializer call
// only when the call spells none of the initializer's English labels. A label written as a
// trailing-closure label, or after a generic argument list, or after a comment, a raw string or
// an interpolation holding `)`, keeps the row. Calls that spell no label are still dropped.
// API: `AuditReport.droppingUnspelledInitializers(_:modeCTexts:)` (public since W08).
//
// The occurrences are those `swiftc -index-file` records for these shapes (measured on
// Swift 6.4.2: a constructor occurrence, kind 22, roles 73764, at the type name's first scalar,
// UTF-8 column; for `T.init(…)` at `init`).

import Foundation
import Testing
import GikhCore

struct InitializerCallCase: Sendable, CustomTestStringConvertible {
    let label: String
    /// The Mode C text; its first line is the `#sourceLocation` line.
    let text: String
    /// 1-based line of the call.
    let line: Int
    /// The token the occurrence is recorded at: its first occurrence on `line`.
    let at: String
    /// The initializer's name as the index records it.
    let initializer: String
    /// True if the occurrence must be kept (the call spells an English label of it).
    let kept: Bool
    var testDescription: String { label }
}

private let header = "#sourceLocation(file: \"src/v.gikh\", line: 1)\n"

private let initializerCases: [InitializerCallCase] = [
    // Kept: an English label is spelled somewhere in the call.
    InitializerCallCase(
        label: "trailing-closure label on the same line",
        text: header + "let v = Button { print(\"x\") } label: { Text(\"a\") }\n",
        line: 2, at: "Button", initializer: "init(action:label:)", kept: true),
    InitializerCallCase(
        label: "trailing-closure label on a later line",
        text: header + "let v = Button {\n    print(\"y\")\n}\nlabel: {\n    Text(\"b\")\n}\n",
        line: 2, at: "Button", initializer: "init(action:label:)", kept: true),
    InitializerCallCase(
        label: "two labelled trailing closures after an unlabelled one",
        text: header + "let m = Menu { Text(\"a\") } label: { Text(\"b\") } primaryAction: { }\n",
        line: 2, at: "Menu", initializer: "init(content:label:primaryAction:)", kept: true),
    InitializerCallCase(
        label: "a labelled trailing closure after an empty argument list",
        text: header + "let m = Menu() { Text(\"a\") } primaryAction: { }\n",
        line: 2, at: "Menu", initializer: "init(content:primaryAction:)", kept: true),
    InitializerCallCase(
        label: "generic argument list with a comma",
        text: header + "let a = Dictionary<String, Int>(uniqueKeysWithValues: [(\"a\", 1)])\n",
        line: 2, at: "Dictionary", initializer: "init(uniqueKeysWithValues:)", kept: true),
    InitializerCallCase(
        label: "generic argument list with a comma, label on the next line",
        text: header + "let b = Dictionary<String, Int>(\n    uniqueKeysWithValues: [(\"b\", 2)])\n",
        line: 2, at: "Dictionary", initializer: "init(uniqueKeysWithValues:)", kept: true),
    InitializerCallCase(
        label: "nested generic arguments, call wrapped in parentheses",
        text: header + "let c = (Dictionary<String, [Int]>(uniqueKeysWithValues: [(\"c\", [3])]))\n",
        line: 2, at: "Dictionary", initializer: "init(uniqueKeysWithValues:)", kept: true),
    InitializerCallCase(
        label: "a tuple type in the generic arguments",
        text: header + "let d = Array<(Int, Int)>(repeating: (0, 0), count: 2)\n",
        line: 2, at: "Array", initializer: "init(repeating:count:)", kept: true),
    InitializerCallCase(
        label: "generic arguments with a comma, then a trailing closure, after await",
        text: header + "let e = await Task<Int, Never>(priority: nil) { 1 }.value\n",
        line: 2, at: "Task", initializer: "init(name:priority:operation:)", kept: true),
    InitializerCallCase(
        label: "a block comment holding ) before the label",
        text: header + "let f = try Data(/* ) */ contentsOf: u)\n",
        line: 2, at: "Data", initializer: "init(contentsOf:options:)", kept: true),
    InitializerCallCase(
        label: "a line comment holding ) before the label",
        text: header + "let g = URL(\n    // a ) here\n    fileURLWithPath: \"/\")\n",
        line: 2, at: "URL", initializer: "init(fileURLWithPath:)", kept: true),
    InitializerCallCase(
        label: "a raw string ending in a backslash before the label",
        text: header + "let h = Text(#\"\\\"#, tableName: \"T\")\n",
        line: 2, at: "Text", initializer: "init(_:tableName:bundle:comment:)", kept: true),
    InitializerCallCase(
        label: "an interpolation holding a string with ) before the label",
        text: header + "let i = Text(\"\\(f(\")\"))\", tableName: \"T\")\n",
        line: 2, at: "Text", initializer: "init(_:tableName:bundle:comment:)", kept: true),
    // Kept already at the W08 head (controls).
    InitializerCallCase(
        label: "a label inside the parentheses",
        text: header + "let j = Button(action: { }) { Text(\"b\") }\n",
        line: 2, at: "Button", initializer: "init(action:label:)", kept: true),
    InitializerCallCase(
        label: "generic arguments without a space",
        text: header + "let k = Set<Int>(minimumCapacity: 4)\n",
        line: 2, at: "Set", initializer: "init(minimumCapacity:)", kept: true),
    InitializerCallCase(
        label: "explicit .init after generic arguments",
        text: header + "let l = Dictionary<String, Int>.init(uniqueKeysWithValues: [])\n",
        line: 2, at: "init", initializer: "init(uniqueKeysWithValues:)", kept: true),
    // Dropped: the call spells no English label of the initializer.
    InitializerCallCase(
        label: "defaulted arguments only",
        text: header + "let m = Capsule()\n",
        line: 2, at: "Capsule", initializer: "init(style:)", kept: false),
    InitializerCallCase(
        label: "an unlabelled trailing closure only",
        text: header + "let n = HStack { Text(\"c\") }\n",
        line: 2, at: "HStack", initializer: "init(alignment:spacing:content:)", kept: false),
    InitializerCallCase(
        label: "an unlabelled trailing closure over several lines, then a modifier",
        text: header + "let o = VStack {\n    Text(\"c\")\n}\n.padding()\n",
        line: 2, at: "VStack", initializer: "init(alignment:spacing:content:)", kept: false),
    InitializerCallCase(
        label: "the initializer's label spelled only inside its trailing closure, by another call",
        text: header + "let p = VStack { Text(\"a\").frame(alignment: .leading) }\n",
        line: 2, at: "VStack", initializer: "init(alignment:spacing:content:)", kept: false),
    InitializerCallCase(
        label: "the initializer's label spelled only by the next statement's call",
        text: header + "let q = HStack { Text(\"c\") }\nlet r = f(spacing: 2)\n",
        line: 2, at: "HStack", initializer: "init(alignment:spacing:content:)", kept: false),
    InitializerCallCase(
        label: "an unlabelled argument and generic arguments with a comma",
        text: header + "let s = Pair<Int, Int>(1)\n",
        line: 2, at: "Pair", initializer: "init(_:extra:)", kept: false),
    InitializerCallCase(
        label: "an unlabelled argument only",
        text: header + "let t = Text(\"a\")\n",
        line: 2, at: "Text", initializer: "init(_:tableName:bundle:comment:)", kept: false),
]

@Suite struct W08R_1_AuditInitializers {

    static let file = "Sources/App/v.swift"

    /// The UTF-8 column (1-based) of the first `token` on `line` of `text`.
    static func column(of token: String, line: Int, in text: String) throws -> Int {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
        guard line >= 1, line <= lines.count, let range = lines[line - 1].range(of: token) else {
            throw W08RFailure("no \(token) on line \(line)")
        }
        return lines[line - 1][..<range.lowerBound].utf8.count + 1
    }

    static func occurrence(_ testCase: InitializerCallCase) throws -> IndexOccurrence {
        IndexOccurrence(
            module: "App", file: file, line: testCase.line,
            column: try column(of: testCase.at, line: testCase.line, in: testCase.text),
            roles: IndexRoles(rawValue: 73764), kind: 22, subkind: 0, name: testCase.initializer,
            usr: "s:7SwiftUI4TypeV\(testCase.initializer.utf8.count)fixture", relations: [])
    }

    @Test(arguments: initializerCases)
    func anInitializerCallIsKeptExactlyWhenItSpellsAnEnglishLabel(_ testCase: InitializerCallCase) throws {
        let occurrence = try Self.occurrence(testCase)
        let result = AuditReport.droppingUnspelledInitializers([occurrence], modeCTexts: [Self.file: testCase.text])
        if testCase.kept {
            #expect(result == [occurrence], "dropped, but the call spells an English label: \(testCase.label)")
        } else {
            #expect(result.isEmpty, "kept, but the call spells no English label: \(testCase.label)")
        }
    }

    /// All cases in one Mode C file, each call on its own lines: the decision for one call does not
    /// depend on the calls around it.
    @Test func theDecisionsHoldWithAllCallsInOneFile() throws {
        var text = header
        var occurrences: [IndexOccurrence] = []
        var expected: [IndexOccurrence] = []
        for testCase in initializerCases {
            // Lines already in `text` (it ends in "\n"); the case's line 2 becomes line `offset + 1`.
            let offset = text.split(separator: "\n", omittingEmptySubsequences: true).count
            text += String(testCase.text.dropFirst(header.count))
            let line = testCase.line + offset - 1
            let occurrence = IndexOccurrence(
                module: "App", file: Self.file, line: line, column: try Self.column(of: testCase.at, line: line, in: text),
                roles: IndexRoles(rawValue: 73764), kind: 22, subkind: 0, name: testCase.initializer,
                usr: "s:fixture\(occurrences.count)", relations: [])
            occurrences.append(occurrence)
            if testCase.kept { expected.append(occurrence) }
        }
        let result = AuditReport.droppingUnspelledInitializers(occurrences, modeCTexts: [Self.file: text])
        let missing = expected.filter { !result.contains($0) }.map(\.name)
        let extra = result.filter { !expected.contains($0) }.map(\.name)
        #expect(missing.isEmpty && extra.isEmpty, "dropped: \(missing); kept: \(extra)")
    }

    /// Occurrences that are not initializer references, or not in a Mode C file, pass through.
    @Test func otherOccurrencesAreKept() throws {
        let text = header + "let n = HStack { Text(\"c\") }\n"
        let notInit = IndexOccurrence(
            module: "App", file: Self.file, line: 2, column: 9, roles: IndexRoles(rawValue: 65540), kind: 6, subkind: 0,
            name: "HStack", usr: "s:7SwiftUI6HStackV", relations: [])
        let otherFile = IndexOccurrence(
            module: "App", file: "Sources/App/other.swift", line: 2, column: 9, roles: IndexRoles(rawValue: 73764),
            kind: 22, subkind: 0, name: "init(alignment:spacing:content:)", usr: "s:x", relations: [])
        let result = AuditReport.droppingUnspelledInitializers([notInit, otherFile], modeCTexts: [Self.file: text])
        #expect(result == [notInit, otherFile])
    }
}
