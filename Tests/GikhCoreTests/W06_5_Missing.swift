// W06.5: English words with no lexicon entry stay English and are reported.
// Plan: docs/w06-test-plan.md section 6 (the script check W06.5.sh is separate).

import Foundation
import Testing
import GikhCore

@Suite struct W06_5_Missing {

    static let expectedWarnings = [
        #"missing.swift:1:8: warning: no lexicon word for "Widget"; it stays English in "Widget""#,
        #"missing.swift:2:9: warning: no lexicon word for "frobnicate"; it stays English in "frobnicateCount""#,
        #"missing.swift:3:9: warning: no lexicon word for "http"; it stays English in "httpHeader""#,
        #"missing.swift:4:9: warning: "list" would be written "רשימה", the word of the keyword "enum"; the name stays English"#,
        #"missing.swift:7:5: warning: no lexicon word for "widget"; it stays English in "widget""#,
        #"missing.swift:7:14: warning: no lexicon word for "Widget"; it stays English in "Widget""#,
    ]

    static let expectedUntranslatedWords = ["widget", "frobnicate", "http"]

    static let expectedKinds: [ABWarning.Kind] = [
        .untranslatedWord(word: "Widget", name: "Widget"),
        .untranslatedWord(word: "frobnicate", name: "frobnicateCount"),
        .untranslatedWord(word: "http", name: "httpHeader"),
        .keywordCollision(name: "list", yiddish: "רשימה", keyword: "enum"),
        .untranslatedWord(word: "widget", name: "widget"),
        .untranslatedWord(word: "Widget", name: "Widget"),
    ]

    @Test func latinWordsStayAndTheirNeighboursAreTranslated() throws {
        let r = try W06.aToB("missing")
        W06.expectBytes(r.text, try W06.golden("missing"), "missing: A→B text")
    }

    @Test func everyMissingWordAndTheCollisionIsWarnedAtItsPlace() throws {
        let r = try W06.aToB("missing")
        W06.expectLines(W06.warningLines(r.warnings, file: "missing.swift"), Self.expectedWarnings, "missing: warnings")
    }

    @Test func untranslatedWordsAreLookupKeysInOrderOfFirstUse() throws {
        let r = try W06.aToB("missing")
        W06.expectLines(r.untranslatedWords, Self.expectedUntranslatedWords, "missing: untranslatedWords")
    }

    @Test func warningKinds() throws {
        let r = try W06.aToB("missing")
        W06.expectLines(r.warnings.map { W06.fp($0.kind) }, Self.expectedKinds.map { W06.fp($0) }, "missing: warning kinds")
    }
}
