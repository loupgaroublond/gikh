// Task 0116, F5 (D-0072 item 4, correcting D-0069 item 4): an initializer's argument label is not
// a use of a member of the type. `CGPoint(x: …, y: …)` must not yield `Foundation.CGPoint y`.
//
// What the index records (measured, Swift 6.4.2; fixture Tests/Fixtures/W08R/labels, the dump of
// `project/Labels.swift` indexed with `xcrun swiftc -index-file`): the call of a memberwise
// initializer (a C struct's `CGPoint(x:y:)`, `NSRange(location:length:)`, `CGSize(width:height:)`,
// and a Swift struct's own) records each argument label as a reference to the stored property of
// that name, with the roles reference + containedBy (65540) only, on whatever line the label is
// written. A member that is really used has `read` (8) or `write` (16) among its roles, a key path
// (`\CGPoint.y`, `\.x`) included, and an accessor occurrence beside it. An overlay initializer
// (`CGPoint(x: 1, y: 2)` with `Int`s) records no label at all.
//
// Expected uses below are those lines only: label lines 7, 9, 10, 13, 15, 16 and 17 give none.
// The labels on lines 9–10 and 15–16 are on other lines than the call, so a rule keyed to "the
// same line as the initializer" fails here.

import Foundation
import Testing
import GikhCore

@Suite struct W08R_5_ArgumentLabels {

    static func symbols() throws -> [ResolvedSymbol] {
        let occurrences = try IndexDump.parse(try W08R.text("labels/index-dump.tsv"))
        return IndexResolution.resolve(
            occurrences: occurrences, isProjectFile: W08.isProjectFile,
            excludedUSRs: IndexResolution.projectUSRs(in: occurrences, isProjectFile: W08.isProjectFile),
            table: try W08R.graphTable("labels"), config: try W08R.config("labels/config.yaml"))
    }

    static func lines(_ namespace: String, _ signature: String, _ kind: ScanKind, in symbols: [ResolvedSymbol]) -> [Int]? {
        let matching = symbols.filter {
            W08R.sameScalars($0.namespace.path, namespace) && W08R.sameScalars($0.english.text, signature)
                && $0.kind == kind
        }
        guard let symbol = matching.first else { return nil }
        return symbol.uses.map(\.line)
    }

    @Test(arguments: [
        ("Foundation.CGPoint", "x", [20, 21]),
        ("Foundation.CGPoint", "y", [11, 11, 12]),
        ("Foundation._NSRange", "location", [19]),
        ("Foundation._NSRange", "length", [19]),
        ("Foundation.CGSize", "width", [19]),
    ])
    func aMemberIsUsedOnlyWhereItIsReadOrWritten(_ namespace: String, _ name: String, _ expected: [Int]) throws {
        let symbols = try Self.symbols()
        let actual = Self.lines(namespace, name, .variable, in: symbols)
        #expect(actual == expected, "\(namespace) \(name): uses on lines \(actual.map(String.init(describing:)) ?? "none")")
    }

    @Test func aFieldNamedOnlyAsAnArgumentLabelIsNotUsed() throws {
        let symbols = try Self.symbols()
        let height = Self.lines("Foundation.CGSize", "height", .variable, in: symbols)
        #expect(height == nil, "Foundation.CGSize height has uses on lines \(height ?? [])")
    }

    /// No field of the three C structs has a use on a line where it is only an argument label
    /// (lines 9, 10, 15, 16 also hold real reads of `CGRect`'s `minX`, `minY`: those stay).
    @Test func noFieldUseIsOnALabelLine() throws {
        let symbols = try Self.symbols()
        let labelLines: Set<Int> = [7, 9, 10, 13, 15, 16, 17]
        let fieldTypes: Set<String> = ["Foundation.CGPoint", "Foundation.CGSize", "Foundation._NSRange"]
        for symbol in symbols where symbol.kind == .variable && fieldTypes.contains(symbol.namespace.path) {
            let bad = symbol.uses.map(\.line).filter(labelLines.contains)
            #expect(bad.isEmpty, "\(symbol.namespace.path) \(symbol.english.text) is used on label lines \(bad)")
        }
    }

    /// Controls (pass at the W08 head): the initializers themselves stay, resolved through the
    /// imported C type (TL §3.3 step 3d), and the member reads of `CGRect` stay.
    @Test(arguments: [
        ("Foundation.CGPoint", "init(x:y:)", ScanKind.initializer, [7, 8]),
        ("Foundation._NSRange", "init(location:length:)", ScanKind.initializer, [13, 14]),
        ("Foundation.CGSize", "init(width:height:)", ScanKind.initializer, [17]),
        ("Foundation.CGRect", "midX", ScanKind.variable, [7]),
        ("Foundation.CGRect", "minY", ScanKind.variable, [10]),
        ("Foundation.CGRect", "height", ScanKind.variable, [17]),
    ])
    func theInitializersAndTheRealReadsStay(_ namespace: String, _ name: String, _ kind: ScanKind, _ expected: [Int]) throws {
        let actual = Self.lines(namespace, name, kind, in: try Self.symbols())
        #expect(actual == expected, "\(namespace) \(name): \(actual.map(String.init(describing:)) ?? "none")")
    }
}
