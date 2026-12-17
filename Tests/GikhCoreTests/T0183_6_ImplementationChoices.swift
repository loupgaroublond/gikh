// Task 0183, implementation lane: tests of the choices the implementation made where the locked suites
// T0183_1 to T0183_5 and D-0139 leave a point open (report: evidence/W09/0183-impl-report.md; decision
// D-0188). Not locked by this lane.
//  * the model rule of task 0214 writes no alias for a model whose name is already its ASCII name, and no
//    forwarder for such a property (the T0183 programs declare `@Model final class Item { var n: Int }`;
//    the alias `typealias Item = Item` and the forwarder `var n` would redeclare them);
//  * a model with a Yiddish name and a Latin property keeps the alias and forwards only the Yiddish ones.

import Foundation
import Testing
import GikhCore

@Suite struct T0183_6_ImplementationChoices {

    typealias Lane = T0214_2_ImplementationChoices

    /// A model whose class and property names are Latin: nothing renamed, nothing inserted, round trip.
    @Test func aModelWhoseNamesAreAlreadyASCIIGetsNoAliasAndNoForwarder() throws {
        let source = """
            אימפּאָרט ״גיך־דאַטן
            @״מאָדעל
            ענדגילטיק קלאַס Item {
                באַשטימען n: ״גאַנץ = 0
            }

            """
        let result = try Lane.convert([source])
        let code = Lane.code(result.file)
        #expect(!code.contains("typealias"), "an alias was written\n\(code)")
        #expect(!code.contains("newValue"), "a forwarder was written\n\(code)")
        #expect(code.contains("final class Item {"), "\(code)")
        try Lane.roundTrip(result)
    }

    /// A Yiddish model with one Latin and one Yiddish property: the alias stays, only the Yiddish property
    /// is renamed and forwarded.
    @Test func onlyTheNamesThatAreNotASCIIAreForwarded() throws {
        let source = """
            אימפּאָרט ״גיך־דאַטן
            @״מאָדעל
            ענדגילטיק קלאַס ״בוך {
                באַשטימען n: ״גאַנץ = 0
                באַשטימען טיטל: ״שטריקל = ""
            }

            """
        let result = try Lane.convert([source])
        let code = Lane.code(result.file)
        Lane.expectContains(code, ["typealias ״בוך = ", "var טיטל: "])
        #expect(!code.contains("var n: Int {"), "a forwarder was written for `n`\n\(code)")
        #expect(code.components(separatedBy: "newValue").count == 2, "not exactly one forwarder\n\(code)")
        try Lane.roundTrip(result)
    }
}
