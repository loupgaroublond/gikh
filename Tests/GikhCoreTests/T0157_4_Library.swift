// Task 0157, the library itself (report: evidence/W09/0157-0158-tests-report.md): against the ביבליאָטעק of this
// build (the products directory beside `gikh`, as T0151_2_Library finds it), a probe program uses every static
// wrapper of an `extension P where Self == T` beside the English it stands for, in the same generic context, and
// the two functions' SIL (`swiftc -emit-sil`, after mandatory inlining) must reference the same declarations.
// That is check W09x.11's property, on all 37 wrappers of the shape instead of the 9 lines the example apps use.
//
// RED at the head for 12 of the 37 (the others have no namesake on the concrete type or a refining protocol):
// `red`, `white`, `yellow` reach `Color`'s; `primary`, `secondary` `HierarchicalShapeStyle`'s; `bar`
// `Material`'s; `dateTime`, both `iso8601` of FormatStyle, both of ParseStrategy and `number` for
// `Decimal.FormatStyle` reach `ParseableFormatStyle`'s. Green only after the library is regenerated with the
// generator's new form. No Yiddish word is pinned: the names come from `CompiledBibliotek.manifest`.

import Foundation
import Testing
import GikhCore

@Suite struct T0157_4_Library {

    /// One wrapper: the generic context an English call site gives (`use<S: P>(_:) where …`), the English member
    /// and the manifest namespace of its entry.
    struct Probe: Sendable, CustomTestStringConvertible {
        let context: String
        let english: String
        let namespace: String
        var testDescription: String { "\(context) .\(english)" }
    }

    static func format(_ input: String) -> String { "S: FormatStyle where S.FormatInput == \(input)" }

    static let probes: [Probe] =
        ["red", "white", "yellow", "primary", "secondary", "bar", "regularMaterial", "background"].map {
            Probe(context: "S: ShapeStyle", english: $0, namespace: "SwiftUI.ShapeStyle")
        }
        + [
            Probe(context: format("Date"), english: "dateTime", namespace: "Foundation.FormatStyle"),
            Probe(context: format("Date"), english: "iso8601", namespace: "Foundation.FormatStyle"),
            Probe(context: format("DateComponents"), english: "iso8601", namespace: "Foundation.FormatStyle"),
            Probe(context: "S: ParseStrategy where S.ParseOutput == Date", english: "iso8601", namespace: "Foundation.ParseStrategy"),
            Probe(context: "S: ParseStrategy where S.ParseOutput == DateComponents", english: "iso8601", namespace: "Foundation.ParseStrategy"),
        ]
        + ["Decimal", "Double", "Float", "Float16", "Int", "Int8", "Int16", "Int32", "Int64", "UInt", "UInt8", "UInt16", "UInt32", "UInt64"].map {
            Probe(context: format($0), english: "number", namespace: "Foundation.FormatStyle")
        }
        + [
            Probe(context: "S: PickerStyle", english: "menu", namespace: "SwiftUI.PickerStyle"),
            Probe(context: "S: PickerStyle", english: "segmented", namespace: "SwiftUI.PickerStyle"),
            Probe(context: "S: PrimitiveButtonStyle", english: "borderless", namespace: "SwiftUI.PrimitiveButtonStyle"),
            Probe(context: "S: PrimitiveButtonStyle", english: "plain", namespace: "SwiftUI.PrimitiveButtonStyle"),
            Probe(context: "S: FormStyle", english: "grouped", namespace: "SwiftUI.FormStyle"),
            Probe(context: "S: LabelStyle", english: "iconOnly", namespace: "SwiftUI.LabelStyle"),
            Probe(context: "S: ToggleStyle", english: "switch", namespace: "SwiftUI.ToggleStyle"),
            Probe(context: "S: Transition", english: "opacity", namespace: "SwiftUI.Transition"),
            Probe(context: "S: Transition", english: "scale", namespace: "SwiftUI.Transition"),
            Probe(context: "S: SymbolEffect", english: "bounce", namespace: "Symbols.SymbolEffect"),
        ]

    /// The 12 that reach another declaration at the head.
    static let differingAtTheHead: Set<Int> = [0, 1, 2, 3, 4, 5, 8, 9, 10, 11, 12, 13]

    static func yiddish(_ probe: Probe) throws -> String {
        guard
            let found = CompiledBibliotek.manifest.entries.first(where: {
                $0.namespace.path == probe.namespace && $0.english.text == probe.english
            })
        else { throw GenFixtureFailure("the manifest has no entry \(probe.namespace) \(probe.english)") }
        return found.yiddish.baseName
    }

    /// `use<i>`, `english<i>()` and `yiddish<i>()` for every probe, and the SIL of the file.
    static func sil() throws -> String {
        let work = try W08R.temporaryDirectory("t0157")
        defer { try? FileManager.default.removeItem(at: work) }
        var source = "import SwiftUI\nimport Symbols\nimport \(CompiledBibliotek.manifest.umbrella)\n"
        for (index, probe) in probes.enumerated() {
            let parts = probe.context.components(separatedBy: " where ")
            let requirement = parts.count > 1 ? " where " + parts[1] : ""
            source += "@MainActor func use\(index)<\(parts[0])>(_ s: S)\(requirement) {}\n"
            source += "@MainActor func english\(index)() { use\(index)(.\(probe.english)) }\n"
            source += "@MainActor func yiddish\(index)() { use\(index)(.\(try yiddish(probe))) }\n"
        }
        try W08R.write(source, to: work.appending(path: "probes.swift"))
        let result = try W08R.xcrun(
            ["swiftc", "-swift-version", "6", "-I", try T0157.products().path, "-parse-as-library", "-module-name", "Probes",
             "-emit-sil", "-o", "probes.sil", "probes.swift"], in: work)
        guard result.status == 0 else {
            throw GenFixtureFailure("the probes do not compile: \(T0157.firstLines(result.standardError))")
        }
        return String(decoding: try Data(contentsOf: work.appending(path: "probes.sil")), as: UTF8.self)
    }

    @Test func thereAreThirtySevenProbesOneForEachWrapperOfTheShape() throws {
        // The library's sources have one static per `where Self ==` extension; the table above has one probe each.
        var extensions = 0
        for file in try T0157.librarySources() {
            extensions += file.text.split(separator: "\n").filter { $0.hasPrefix("extension ") && $0.contains(" where Self == ") }.count
        }
        #expect(extensions == 37)
        #expect(Self.probes.count == 37)
    }

    @Test func everyWrapperReferencesWhatTheEnglishReferences() throws {
        let sil = try Self.sil()
        var differing: [String] = []
        for (index, probe) in Self.probes.enumerated() {
            let english = try T0157.references(of: "english\(index)()", inSIL: sil)
            let yiddish = try T0157.references(of: "yiddish\(index)()", inSIL: sil)
            #expect(english.count == 2, "\(probe): the English references the static and `use`: \(english)")
            if english != yiddish { differing.append("\(probe): English \(english.first ?? ""), wrapper \(yiddish.first ?? "")") }
        }
        #expect(differing.isEmpty, "\(differing.count) of \(Self.probes.count) wrappers reach another declaration:\n\(differing.joined(separator: "\n"))")
    }

    @Test func theWrappersThatNeededNoRuleStillAgree() throws {
        // Passes at the head (25 of the 37) and must keep passing.
        let sil = try Self.sil()
        for (index, probe) in Self.probes.enumerated() where !Self.differingAtTheHead.contains(index) {
            let english = try T0157.references(of: "english\(index)()", inSIL: sil)
            let yiddish = try T0157.references(of: "yiddish\(index)()", inSIL: sil)
            #expect(english == yiddish, "\(probe): English \(english), wrapper \(yiddish)")
        }
    }

    @Test func everyStaticOfASelfEqualityExtensionInTheLibraryHasTheForm() throws {
        // The rule on the sources that are compiled: no block `extension P where Self == T` forwards through
        // `Self.`; each has the helper.
        var wrong: [String] = []
        var count = 0
        for file in try T0157.librarySources() {
            for block in T0157.selfEqualityBlocks(file.text) {
                count += 1
                if !block.contains("func viaProtocol<") || !block.contains("let member = viaProtocol(.") || block.contains("        Self.") {
                    wrong.append(String(block.split(separator: "\n").first ?? ""))
                }
            }
        }
        #expect(count == 37)
        #expect(wrong.isEmpty, "\(wrong.count) without the form: \(wrong.prefix(5))")
    }
}
