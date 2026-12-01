// Task 0134, finding 2 of the W09 B→C review (evidence/W09/btoc-review.md; D-0098): a protocol the
// program declares in ANOTHER file of the target is the program's own. Rules pinned here:
//  * a type name in the target facts' declared names counts like a type the file declares: the
//    signature rule (docs/b-to-c.md §4.8: functions with their labels, `static let`/`var`
//    requirements, extensions that list the protocol) and W04's base-name rule over the fallback
//    table (§4.2) give nothing for it;
//  * the same protocol name in a target that does not declare it is the framework's and is
//    rewritten as before; in the same file, another type's framework protocol is still rewritten;
//  * the prepass records no renamed property for a protocol of the program's own (it already does).

import Testing
import GikhCore

@Suite struct T0134_2_OwnProtocolAcrossFiles {

    static let target = ["own-protocol/model.gikh", "own-protocol/main.gikh"]

    @Test func aProtocolDeclaredInAnotherFileIsTheProgramsOwn() throws {
        // The review's reproduction (English prints 2 and 2, the head's Mode C 1 and 1): with the
        // conformer rewritten and the protocol not, the default implementation wins.
        let file = try T0134.transpile("own-protocol/main.gikh", in: Self.target)
        W09.expectCodeLines(file, try T0134.text("own-protocol/main.expected"))
        #expect(T0134.fallbacks(file) == ["12 id", "13 id"])
        #expect(T0134.inserted(file) == [])
        try T0134.expectSound(file, try T0134.text("own-protocol/main.gikh"))
    }

    @Test func theFileThatDeclaresTheProtocolsIsLeftAlone() throws {
        let file = try T0134.transpile("own-protocol/model.gikh", in: Self.target)
        W09.expectCodeLines(file, try T0134.text("own-protocol/model.expected"))
        W09.expectNoRewrite(file)
    }

    @Test func theSameNamesFromTheFrameworkAreStillRewritten() throws {
        // The target is main.gikh alone: `״פארעם`, `״באפעל` and `״מאדיפיקאטאר` are Kit's.
        let file = try T0134.transpile("own-protocol/main.gikh", in: ["own-protocol/main.gikh"])
        W09.expectCodeLines(file, try T0134.text("own-protocol/main.framework.expected"))
        #expect(T0134.fallbacks(file) == ["2 path", "2 in", "5 configuration", "9 body", "9 content", "12 id", "13 id"])
        #expect(T0134.inserted(file) == ["9 \(fp("content"))"])
    }

    @Test func theBaseNameRuleOfTheFallbackTableStandsBackToo() throws {
        // `שטח` is in the fallback table for `״פארעם` and not a dictionary-2 requirement, so W04's
        // base-name rule decides it (ModeCWriter): not for the program's own protocol.
        var entries = try W09.manifest().requirementFallbacks
        entries.append(
            FallbackEntry(
                kind: .requirement, protocolName: "\u{05F4}פארעם", englishProtocol: "Shape", member: "שטח",
                englishMember: "area", task: "0092", location: nil))
        let table = try FallbackTable(entries: entries)
        let modeB = """
            סטרוקטור ״ק: ״פארעם {
                בייטל שטח: Int { 0 }
            }

            """
        let own = try T0134.transpile(
            text: modeB, facts: TargetFacts(declaredNames: ["שטח", "\u{05F4}פארעם", "\u{05F4}ק"]), fallbacks: table)
        T0134.expectLine(own, 2, "    var שטח: Int { 0 }", "the program's own protocol")
        W09.expectNoRewrite(own)
        let framework = try T0134.transpile(
            text: modeB, facts: TargetFacts(declaredNames: ["שטח", "\u{05F4}ק"]), fallbacks: table)
        T0134.expectLine(framework, 2, "    var area: Int { 0 }", "the framework's protocol")
    }

    @Test func thePrepassRecordsNothingForAnOwnProtocol() throws {
        let facts = try T0134.facts(Self.target)
        #expect(
            facts.properties.map { fp($0.type) + fp($0.yiddish) + fp($0.english) }
                == [fp("\u{05F4}רעצעפט") + fp("איידי") + fp("id")])
        #expect(facts.memberwiseTypes.map(fp) == [fp("\u{05F4}רעצעפט")])
        let names = facts.declaredNames.map(fp)
        #expect(names.contains(fp("\u{05F4}פארעם")) && names.contains(fp("\u{05F4}באפעל")))
    }
}
