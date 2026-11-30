// Task 0110 (D-0065) and the recording half of task 0107: overload families. HELD until the API below exists
// (Tests/Fixtures/W07/families/held/W07_11_Families.swift.txt); the rules are R1-R3 of
// evidence/W07/0110-tests-report.md, the fixture is Tests/Fixtures/W07/families/ (real swiftc 6.4.2 interface of
// Kit.swift beside it; every case numbered there).
//
// The rules tested. A CALL SHAPE of an overload is what a call writes: the labels in parentheses (a defaulted or
// variadic parameter may be left out) and the trailing closures (a suffix of the written parameters whose types
// are functions and that are not `@autoclosure`, D-0074 item 4; not for subscripts). Two overloads of one base name in one namespace, both static or both not,
// both called or both read, are CONFUSABLE when they share a call shape, except, for initializers and
// subscripts, shapes that write no translated label (only `_` and a property wrapper's `wrappedValue`): those
// reach the English originals directly, as in English (D-0061). A requirement and its default implementation are
// one member.
//  R1 (completion): an overload that no rule of its own skips (BG §6.3) and that is confusable with a selected or
//     added overload is added and wrapped like a selected one (fixpoint).
//  R2 (together or not at all): when an overload so selected or added cannot be wrapped for want of words
//     (missing, ambiguous, another keyword's word), every overload connected to it by confusability is withheld:
//     a selected one becomes unwrapped with that word reason, fallback `untranslated`, `words` the words that
//     are missing (in the order of the overloads lacking them); the overload lacking words is recorded in
//     `incompleteFamilies`.
//  R3 (recorded, not withheld): an overload skipped by a rule of its own (D-0061's disfavored original reachable
//     without a Yiddish label, variadic, unsupported feature, deprecated) never withholds its family; when it
//     is confusable with a wrapped overload it is recorded in `incompleteFamilies`, and when a wrapped symbol
//     has it as an overload of the same signature it is also recorded in `unwrappedOverloads` (task 0107).
//  The generator never refuses a selection for an incomplete family.
//
// Rules as in W07Support.swift: Yiddish is compared by scalars, whole texts by UTF-8 bytes; `\u{...}` with braces
// only; no swift-syntax, no subprocess; fixtures only.

import Testing
import GikhCore

enum W07Families {
    static func text(_ name: String) throws -> String { try W07.text("families/\(name)") }

    static func suggestedText() throws -> String { try text("lexicon/suggested.yaml") }

    static func lexicon(suggested: String? = nil) throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: try text("lexicon/canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try suggested ?? suggestedText(), file: "suggested.yaml"),
            candidates: SourceText(text: try text("lexicon/candidates.yaml"), file: "candidates.yaml"))
    }

    /// The fixture's suggested words with one word added (before the trailing comment) or one removed.
    static func suggested(adding line: String? = nil, removing english: String? = nil) throws -> String {
        var lines = try suggestedText().components(separatedBy: "\n")
        if let english {
            let before = lines.count
            lines.removeAll { $0.contains("english: \(english),") }
            guard lines.count == before - 1 else { throw W07Failure("the fixture lexicon has no single word \(english)") }
        }
        if let line, let at = lines.firstIndex(where: { $0.hasPrefix("#") }) { lines.insert(line, at: at) }
        return lines.joined(separator: "\n")
    }

    static func config() throws -> BibliotekConfig {
        try BibliotekConfig.load(SourceText(text: try text("config.yaml"), file: "config.yaml"))
    }

    static func interface() throws -> InterfaceText {
        InterfaceText(module: "Kit", source: SourceText(text: try text("Kit.swiftinterface"), file: "Kit.swiftinterface"))
    }

    static func selectionText() throws -> String { try text("selection.yaml") }

    /// The selection text with its `symbols:` items replaced by `items` (each a flow mapping body).
    static func selection(_ items: [String]) -> String {
        "format: 1\nsymbols:\n" + items.map { "  - {\($0)}\n" }.joined()
    }

    static func generate(selection: String? = nil, lexicon: Lexicon? = nil) throws -> BibliotekGeneration {
        try BibliotekGenerator.generate(
            interfaces: [try interface()], config: try config(),
            selection: try BibliotekSelection.load(SourceText(text: try selection ?? selectionText(), file: "selection.yaml")),
            lexicon: try lexicon ?? Self.lexicon(), sdkVersion: "fixture")
    }

    static func wrapperText(_ g: BibliotekGeneration) throws -> String { try W07Review.wrapper(g).text }

    static func entryTexts(_ m: BibliotekManifest) -> [String] {
        m.entries.map { "\($0.namespace.path) \($0.english.text) \($0.yiddish.text)" }
    }

    static func hasEntry(_ m: BibliotekManifest, _ namespace: String, _ english: String) -> Bool {
        m.entries.contains { scalars($0.namespace.path) == scalars(namespace) && scalars($0.english.text) == scalars(english) }
    }

    static func gapTexts(_ m: BibliotekManifest) -> [String] {
        m.incompleteFamilies.map {
            "\($0.namespace.path) \($0.english.text) \($0.gap.rawValue) [\($0.words.joined(separator: ","))] "
                + "[\($0.siblings.map(\.text).joined(separator: ","))] \($0.shape) \($0.interface):\($0.line)"
        }
    }
}

@Suite struct W07_11_Families {

    // MARK: The whole manifest

    @Test func theManifestIsExactlyTheExpectedText() throws {
        let generation = try W07Families.generate()
        expectW07Bytes(generation.manifest.text, try W07Families.text("expected/manifest.yaml"), "families manifest")
    }

    @Test func theManifestLoadsBackToItself() throws {
        let text = try W07Families.text("expected/manifest.yaml")
        let loaded = try BibliotekManifest.load(SourceText(text: text, file: "manifest.yaml"))
        expectW07Bytes(loaded.text, text, "load(text).text")
        let generated = try W07Families.generate().manifest
        #expect(loaded == generated, "the loaded manifest equals the generated one")
        #expect(loaded.unwrappedOverloads.count == 2 && loaded.incompleteFamilies.count == 4)
    }

    @Test func aManifestWithoutTheNewSectionsLoadsWithEmptyLists() throws {
        let manifest = try W07.expectedManifest()
        #expect(manifest.unwrappedOverloads.isEmpty && manifest.incompleteFamilies.isEmpty)
        let generation = try W07.generate()
        #expect(generation.manifest.unwrappedOverloads.isEmpty && generation.manifest.incompleteFamilies.isEmpty,
                "the main W07 fixture has no family gap")
        #expect(!generation.manifest.text.contains("unwrappedOverloads") && !generation.manifest.text.contains("incompleteFamilies"),
                "an empty section is not written")
    }

    // MARK: R1, completion

    @Test(arguments: [
        ("Kit.Shown", "cover(_:edges:)", "\u{05D3}\u{05E2}\u{05E7}(_:\u{05E8}\u{05D0}\u{05E0}\u{05D3}\u{05DF}:)"),  // (1)
        ("Kit.Shown", "show(align:content:)", "\u{05D5}\u{05D5}\u{05D9}\u{05D9}\u{05D6}(\u{05D2}\u{05DC}\u{05D9}\u{05D9}\u{05DB}\u{05D5}\u{05E0}\u{05D2}:\u{05D0}\u{05D9}\u{05E0}\u{05D4}\u{05D0}\u{05DC}\u{05D8}:)"),  // (3)
        ("Kit.Panel", "init(_:align:edges:)", "(_:\u{05D2}\u{05DC}\u{05D9}\u{05D9}\u{05DB}\u{05D5}\u{05E0}\u{05D2}:\u{05E8}\u{05D0}\u{05E0}\u{05D3}\u{05DF}:)"),  // (8)
        ("Kit.Panel", "subscript(_:slot:size:)", "subscript(_:\u{05E9}\u{05E4}\u{05D0}\u{05DC}\u{05D8}:\u{05D2}\u{05E8}\u{05D9}\u{05D9}\u{05E1}:)"),  // (11)
        ("Kit.Runner", "run(count:label:)", "\u{05DC}\u{05D5}\u{05D9}\u{05E3}(\u{05E6}\u{05D0}\u{05DC}:\u{05E6}\u{05E2}\u{05D8}\u{05DC}:)"),  // (12)
        ("Kit", "step(_:by:)", "\u{05E9}\u{05E8}\u{05D9}\u{05D8}(_:\u{05DE}\u{05D9}\u{05D8}:)"),  // (13)
        ("Kit", "step(_:by:limit:)", "\u{05E9}\u{05E8}\u{05D9}\u{05D8}(_:\u{05DE}\u{05D9}\u{05D8}:\u{05D2}\u{05E8}\u{05E2}\u{05E0}\u{05E2}\u{05E5}:)"),  // (13), through (13)'s first addition
    ])
    func anUnselectedOverloadSharingACallShapeIsWrapped(_ c: (String, String, String)) throws {
        let manifest = try W07Families.generate().manifest
        let hit = manifest.entries.filter { scalars($0.namespace.path) == scalars(c.0) && scalars($0.english.text) == scalars(c.1) }
        #expect(hit.map { scalars($0.yiddish.text) } == [scalars(c.2)], "\(c.0) \(c.1): \(hit.map { fp($0.yiddish) })")
    }

    @Test(arguments: [
        ("Kit.Shown", "cover(_:in:)"),  // (2) its own required label
        ("Kit.Shown", "mark(at:)"),  // (7) a base name in common, no call shape
        ("Kit.Panel", "init(_:spacing:)"),  // (8) shares only the label-free `Panel(1)`, which reaches the originals
        ("Kit.Panel", "make(count:size:)"),  // (10) static, the selected one is not
        ("Kit.Shown", "hold(_:otherwise:)"),  // (14) an autoclosure is no trailing closure: `hold(_:) {}` is not its shape
    ])
    func anOverloadWithNoCallShapeInCommonIsNotAdded(_ c: (String, String)) throws {
        let generation = try W07Families.generate()
        #expect(!W07Families.hasEntry(generation.manifest, c.0, c.1), "\(c.0) \(c.1) must not be added")
        #expect(!generation.manifest.incompleteFamilies.contains { scalars($0.english.text) == scalars(c.1) },
                "\(c.1) is not a family gap")
    }

    @Test func aRequirementAndItsDefaultImplementationAreOneMember() throws {
        let manifest = try W07Families.generate().manifest
        let runs = manifest.entries.filter { $0.namespace.path == "Kit.Runner" }.map { $0.english.text }
        #expect(runs == ["run(count:)", "run(count:label:)"], "\(runs)")
        #expect(!manifest.incompleteFamilies.contains { $0.namespace.path == "Kit.Runner" })
        #expect(manifest.unwrappedOverloads.allSatisfy { $0.namespace.path != "Kit.Runner" })
    }

    @Test func selectingTheSiblingsExplicitlyGivesTheSameLibrary() throws {
        let implicit = try W07Families.generate()
        var items = try W07Families.selectionText().components(separatedBy: "\n")
            .filter { $0.hasPrefix("  - {") }.map { String($0.dropFirst(5).dropLast()) }
        items += [
            "namespace: Kit.Shown, english: \"cover(_:edges:)\"", "namespace: Kit.Shown, english: \"show(align:content:)\"",
            "namespace: Kit.Panel, english: \"init(_:align:edges:)\"", "namespace: Kit.Panel, english: \"subscript(_:slot:size:)\"",
            "namespace: Kit.Runner, english: \"run(count:label:)\"", "namespace: Kit, english: \"step(_:by:)\"",
            "namespace: Kit, english: \"step(_:by:limit:)\"",
        ]
        let explicit = try W07Families.generate(selection: W07Families.selection(items))
        expectW07Bytes(explicit.manifest.text, implicit.manifest.text, "manifest")
        #expect(explicit.files.map(\.text) == implicit.files.map(\.text), "the Swift files are the same")
    }

    @Test func theOrderOfTheSelectionDoesNotMatter() throws {
        let items = try W07Families.selectionText().components(separatedBy: "\n")
            .filter { $0.hasPrefix("  - {") }.map { String($0.dropFirst(5).dropLast()) }
        let forward = try W07Families.generate()
        let backward = try W07Families.generate(selection: W07Families.selection(items.reversed()))
        expectW07Bytes(backward.manifest.text, forward.manifest.text, "manifest, selection reversed")
        #expect(backward.files.map(\.text) == forward.files.map(\.text))
        let again = try W07Families.generate()
        expectW07Bytes(again.manifest.text, forward.manifest.text, "a second run")
    }

    @Test func addedWrappersMirrorTheirOriginals() throws {
        let text = try W07Families.wrapperText(try W07Families.generate())
        // (1): the selected overload's original is disfavored, its added sibling's is not (D-0061 item 2).
        let selected = try W07Review.block(containing: "func \u{05D3}\u{05E2}\u{05E7}<V>(", in: text)
        let added = try W07Review.block(containing: "func \u{05D3}\u{05E2}\u{05E7}<S>(_ style: S, \u{05E8}\u{05D0}\u{05E0}\u{05D3}\u{05DF}", in: text)
        #expect(W07Review.count("@_disfavoredOverload", in: selected) == 1, "cover(_:align:) stays disfavored")
        #expect(W07Review.count("@_disfavoredOverload", in: added) == 0, "cover(_:edges:) is not")
        #expect(W07Review.count("self.cover(style, edges: edges)", in: added) == 1, "it forwards to cover(_:edges:)")
        // (8): init(_:align:edges:) is wrapped. Whether its wrapper is disfavored is not pinned here: English
        // `Panel(1, align: 2)` takes init(_:align:), whose wrapper is disfavored by D-0061 item 2(b), so the Yiddish
        // twin takes the right one only if init(_:align:edges:)'s wrapper ranks no higher (R4 of the report); W07.9
        // compiles that pair (fixture pair 4) and is the judge.
        _ = try W07Review.block(containing: "self.init(value, align: align, edges: edges)", in: text)
        // (2) and (10) are not wrapped.
        #expect(W07Review.count("in frame", in: text) == 0 && W07Review.count("make(count: count, size: size)", in: text) == 0)
    }

    @Test func aDisfavoredOriginalThatNeedsItsYiddishLabelIsWrappedAndNotListed() throws {
        // (15) H2 with D-0061: the last parameter is an autoclosure, so a call without the Yiddish label `fallback`
        // cannot reach the wrapper; the disfavored overload is wrapped beside its twin and is no gap.
        let generation = try W07Families.generate()
        #expect(W07Families.hasEntry(generation.manifest, "Kit.Panel", "init(_:fallback:)"))
        #expect(!generation.manifest.unwrappedOverloads.contains { $0.english.text == "init(_:fallback:)" })
        #expect(!generation.manifest.incompleteFamilies.contains { $0.english.text == "init(_:fallback:)" })
        let text = try W07Families.wrapperText(generation)
        #expect(W07Review.count("\u{05E8}\u{05E2}\u{05D6}\u{05E2}\u{05E8}\u{05D5}\u{05D5} fallback:", in: text) == 2,
                "both overloads of init(_:fallback:) are wrapped")
    }

    // MARK: R2, together or not at all

    @Test func aSiblingWithoutWordsWithholdsItsFamily() throws {
        let generation = try W07Families.generate()
        let manifest = generation.manifest
        // (4): tint(_:) is selected and its words exist, but tint(_:zoom:) lacks `zoom`.
        #expect(!W07Families.hasEntry(manifest, "Kit.Shown", "tint(_:)") && !W07Families.hasEntry(manifest, "Kit.Shown", "tint(_:zoom:)"))
        let expected = try W07.unwrapped("Kit.Shown", "tint(_:)", .missingWords, .untranslated, words: ["zoom"])
        #expect(manifest.unwrapped.map { fp($0) }.contains(fp(expected)), "\(manifest.unwrapped.map { fp($0) })")
        #expect(!manifest.unwrapped.contains { $0.english.text == "tint(_:zoom:)" }, "an added overload is not a selected symbol")
        #expect(W07Review.count("\u{05E4}\u{05D0}\u{05E8}\u{05D1}", in: try W07Families.wrapperText(generation)) == 0, "no wrapper named tint")
        #expect(W07Families.gapTexts(manifest).contains("Kit.Shown tint(_:zoom:) missing-words [zoom] [tint(_:)] tint(_:) Kit.swiftinterface:26"),
                "\(W07Families.gapTexts(manifest))")
    }

    @Test func withTheWordTheWholeFamilyIsWrapped() throws {
        let lexicon = try W07Families.lexicon(suggested: try W07Families.suggested(
            adding: "  - {yiddish: \u{05E4}\u{05D0}\u{05E7}\u{05E1}, english: zoom, note: placeholder}"))
        let manifest = try W07Families.generate(lexicon: lexicon).manifest
        #expect(W07Families.hasEntry(manifest, "Kit.Shown", "tint(_:)") && W07Families.hasEntry(manifest, "Kit.Shown", "tint(_:zoom:)"))
        #expect(!manifest.unwrapped.contains { $0.english.text.hasPrefix("tint") })
        #expect(!manifest.incompleteFamilies.contains { $0.english.text.hasPrefix("tint") })
    }

    @Test func withholdingFollowsTheFamilyThroughAddedOverloads() throws {
        // (13) without `limit`: step(_:by:limit:) lacks it; step(_:by:) shares `step(_:by:)` with it and
        // step(_:) shares `step(_:)` with step(_:by:), so none of the three is wrapped.
        let lexicon = try W07Families.lexicon(suggested: try W07Families.suggested(removing: "limit"))
        let manifest = try W07Families.generate(lexicon: lexicon).manifest
        #expect(!manifest.entries.contains { $0.english.baseName == "step" }, "\(W07Families.entryTexts(manifest))")
        let expected = try W07.unwrapped("Kit", "step(_:)", .missingWords, .untranslated, words: ["limit"])
        #expect(manifest.unwrapped.map { fp($0) }.contains(fp(expected)), "\(manifest.unwrapped.map { fp($0) })")
        #expect(W07Families.gapTexts(manifest).contains("Kit step(_:by:limit:) missing-words [limit] [step(_:by:)] step(_:by:) Kit.swiftinterface:60"),
                "\(W07Families.gapTexts(manifest))")
        // The rest of the library is as before.
        #expect(W07Families.hasEntry(manifest, "Kit.Shown", "cover(_:edges:)"))
    }

    @Test func theMissingWordsOfAddedOverloadsAreListedForTheTranslator() throws {
        let words = try BibliotekGenerator.missingWords(
            interfaces: [try W07Families.interface()], config: try W07Families.config(),
            selection: try BibliotekSelection.load(SourceText(text: try W07Families.selectionText(), file: "selection.yaml")),
            lexicon: try W07Families.lexicon())
        let zoom = words.filter { $0.english == "zoom" }
        #expect(zoom.count == 1 && zoom.first?.ambiguous == false, "\(words.map(\.english))")
        #expect(zoom.first?.usedBy.contains("Kit.Shown tint(_:zoom:)") == true, "\(zoom.first?.usedBy ?? [])")
    }

    // MARK: R3, recorded and not withheld

    @Test func gapsOfTheirOwnAreRecordedAndDoNotWithhold() throws {
        let manifest = try W07Families.generate().manifest
        // (5) deprecated, (6) variadic, (9) D-0061: the selected overloads stay wrapped.
        for english in ["pad(size:)", "pick(_:label:)"] { #expect(W07Families.hasEntry(manifest, "Kit.Shown", english), "\(english)") }
        #expect(W07Families.hasEntry(manifest, "Kit.Panel", "init(_:action:)"))
        #expect(W07Families.gapTexts(manifest) == [
            "Kit.Panel init(_:action:) disfavored-original [] [init(_:action:)] init(_:action:) Kit.swiftinterface:41",
            "Kit.Shown pad() deprecated [] [pad(size:)] pad() Kit.swiftinterface:28",
            "Kit.Shown pick(_:label:) variadic [] [pick(_:label:)] pick(_:) Kit.swiftinterface:31",
            "Kit.Shown tint(_:zoom:) missing-words [zoom] [tint(_:)] tint(_:) Kit.swiftinterface:26",
        ], "\(W07Families.gapTexts(manifest))")
    }

    @Test func overloadsOfAWrappedSignatureWithoutAWrapperAreListed() throws {
        let manifest = try W07Families.generate().manifest
        let texts = manifest.unwrappedOverloads.map { "\($0.namespace.path) \($0.english.text) \($0.gap.rawValue) \($0.interface):\($0.line)" }
        #expect(texts == [
            "Kit.Panel init(_:action:) disfavored-original Kit.swiftinterface:41",
            "Kit.Shown pick(_:label:) variadic Kit.swiftinterface:31",
        ], "\(texts)")
    }

    @Test func theD0061OverloadOfTheMirrorFixtureIsListed() throws {
        // Tests/Fixtures/W07/review2/mirror (locked, task 0108): Box's disfavored `init<S>(_:action:)` is not
        // wrapped while its `String` twin is (W07_9_Mirror); the manifest now says so.
        let manifest = try W07Review2.generate("mirror").manifest
        let texts = manifest.unwrappedOverloads.map { "\($0.namespace.path) \($0.english.text) \($0.gap.rawValue) \($0.interface):\($0.line)" }
        #expect(texts == ["Kit.Box init(_:action:) disfavored-original Kit.swiftinterface:13"], "\(texts)")
        #expect(W07Families.gapTexts(manifest) == [
            "Kit.Box init(_:action:) disfavored-original [] [init(_:action:)] init(_:action:) Kit.swiftinterface:13",
        ], "\(W07Families.gapTexts(manifest))")
    }

    @Test func aSelectionWithoutFamiliesWritesNoNewSection() throws {
        let generation = try W07Families.generate(selection: W07Families.selection([
            "namespace: Kit, english: Shown", "namespace: Kit.Shown, english: \"mark(_:)\"",
        ]))
        #expect(W07Families.entryTexts(generation.manifest).count == 2)
        #expect(generation.manifest.unwrappedOverloads.isEmpty && generation.manifest.incompleteFamilies.isEmpty)
        #expect(!generation.manifest.text.contains("unwrappedOverloads:") && !generation.manifest.text.contains("incompleteFamilies:"))
    }

    // MARK: What `gikh bridge --families` prints

    @Test func theFamiliesTextListsEveryGap() throws {
        let manifest = try W07Families.generate().manifest
        let expected = """
            Kit.Panel init(_:action:): disfavored-original; shares init(_:action:) with init(_:action:)
            Kit.Shown pad(): deprecated; shares pad() with pad(size:)
            Kit.Shown pick(_:label:): variadic; shares pick(_:) with pick(_:label:)
            Kit.Shown tint(_:zoom:): missing-words (zoom); shares tint(_:) with tint(_:)
            4 overloads in incomplete families: missing-words 1, disfavored-original 1, variadic 1, deprecated 1

            """
        expectW07Bytes(manifest.familiesText, expected, "familiesText")
        let none = try W07Families.generate(selection: W07Families.selection(["namespace: Kit.Shown, english: \"mark(_:)\""]))
        expectW07Bytes(none.manifest.familiesText, "0 overloads in incomplete families\n", "familiesText, none")
    }

    // MARK: Reading the new sections

    @Test(arguments: [
        ("gap: variadic,", "gap: sometimes,", "gap", "unknown gap"),
        ("line: 31}", "line: x}", "line", "not a line"),
        ("siblings: [\"pad(size:)\"]", "siblings: [\"pad(size:\"]", "siblings", "not a signature"),
    ])
    func aBadValueInTheNewSectionsIsRefused(_ c: (String, String, String, String)) throws {
        let text = try W07Families.text("expected/manifest.yaml")
        let lines = text.components(separatedBy: "\n")
        guard let n = lines.lastIndex(where: { $0.contains(c.0) }) else { throw W07Failure("no line with \(c.0)") }
        var changed = lines
        changed[n] = changed[n].replacingOccurrences(of: c.0, with: c.1)
        #expect(throws: BibliotekError.invalidValue(SourceLocation(file: "manifest.yaml", line: n + 1), key: c.2, problem: c.3)) {
            _ = try BibliotekManifest.load(SourceText(text: changed.joined(separator: "\n"), file: "manifest.yaml"))
        }
    }

    @Test func anUnknownOrMissingKeyInTheNewSectionsIsRefused() throws {
        let text = try W07Families.text("expected/manifest.yaml")
        let lines = text.components(separatedBy: "\n")
        guard let n = lines.firstIndex(where: { $0.contains("gap: deprecated") }) else { throw W07Failure("no deprecated gap") }
        var extra = lines
        extra[n] = extra[n].replacingOccurrences(of: "line: 28}", with: "line: 28, note: \"x\"}")
        #expect(throws: BibliotekError.unknownKey(SourceLocation(file: "manifest.yaml", line: n + 1), key: "note")) {
            _ = try BibliotekManifest.load(SourceText(text: extra.joined(separator: "\n"), file: "manifest.yaml"))
        }
        var missing = lines
        missing[n] = missing[n].replacingOccurrences(of: ", shape: \"pad()\"", with: "")
        #expect(throws: BibliotekError.missingKey(SourceLocation(file: "manifest.yaml", line: n + 1), key: "shape")) {
            _ = try BibliotekManifest.load(SourceText(text: missing.joined(separator: "\n"), file: "manifest.yaml"))
        }
    }
}
