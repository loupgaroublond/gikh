// Task 0120, finding F2 (evidence/W04/0104-review.md §3 F2; D-0080 item 3): a qualified call
// `״גיך.דרוקן(…)` always means the library's and always compiles, with or without an explicit
// `אימפארט ״גיך` and whether or not the file declares its own `דרוקן`. Rules
// (evidence/W09/btoc-tests-report.md §7):
//  * the qualifier that names the manifest's `Swift` group (`״גיך`) is written as its compiled
//    module name (`_גיך`, a `module` entry) also when the file does not import it: the implicit
//    import (`_GikhImplicitImports.swift`) imports it whenever the library is linked;
//  * the variadic rule checks "the file declares N" only for unqualified calls `N(…)`; a call
//    `״גיך.N(…)` is rewritten even in a file that declares N;
//  * unchanged: an unqualified call in a file that declares N stays Yiddish; an unqualified call
//    otherwise is rewritten (task 0095).

import Testing
import GikhCore

@Suite struct T0120_QualifiedVariadic {

    @Test func aQualifiedCallWithoutAnImportIsTheLibrarysAndCompiles() throws {
        let modeB = """
            ״גיך.דרוקן("א", "ב", אפטיילער: "-")

            """
        let file = try T0120.transpile(modeB)
        T0104.expectCodeLines(
            file,
            """
            _גיך.print("א", "ב", separator: "-")

            """)
        #expect(
            T0120.rewrittenRows(file) == [
                T0120.row(.module, 2, 1, 1, 1, "_גיך", "\u{05F4}גיך"),
                T0120.row(.fallback, 2, 9, 1, 6, "print", "דרוקן"),
                T0120.row(.fallback, 2, 27, 1, 22, "separator", "אפטיילער"),
            ])
        try T0104.expectRoundTrip(modeB, dictionaries: try T0120.dictionaries())
    }

    @Test func aQualifiedCallWithAnExplicitImportIsTheSame() throws {
        let modeB = """
            אימפארט ״גיך
            ״גיך.דרוקן("א")

            """
        let file = try T0120.transpile(modeB)
        T0104.expectCodeLines(
            file,
            """
            import _גיך
            _גיך.print("א")

            """)
        try T0104.expectRoundTrip(modeB, dictionaries: try T0120.dictionaries())
    }

    @Test func aFileWithItsOwnDruknStillReachesTheLibrarysThroughTheQualifier() throws {
        let modeB = """
            פונקציע דרוקן(_ א: Int) {}
            דרוקן(1)
            ״גיך.דרוקן("א", ענדצייכן: "")

            """
        let file = try T0120.transpile(modeB)
        T0104.expectCodeLines(
            file,
            """
            func דרוקן(_ א: Int) {}
            דרוקן(1)
            _גיך.print("א", terminator: "")

            """)
        #expect(
            T0120.rewrittenRows(file) == [
                T0120.row(.module, 4, 1, 3, 1, "_גיך", "\u{05F4}גיך"),
                T0120.row(.fallback, 4, 9, 3, 6, "print", "דרוקן"),
                T0120.row(.fallback, 4, 21, 3, 17, "terminator", "ענדצייכן"),
            ])
        try T0104.expectRoundTrip(modeB, dictionaries: try T0120.dictionaries())
    }

    @Test func anUnqualifiedCallIsUnchanged() throws {
        // Guard: task 0095's rule for an unqualified call in a file that declares nothing.
        let file = try T0120.transpile("דרוקן(\"א\", אפטיילער: \"-\")\n")
        T0104.expectCodeLines(file, "print(\"א\", separator: \"-\")\n")
    }

    @Test func anotherModulesQualifierWithoutAnImportIsNotRewritten() throws {
        // Only the implicitly imported group counts as imported: `״קיט` is not, so its qualifier
        // stays as written (the compiler reports it), and the call is still matched (D-0078).
        let file = try T0120.transpile("״קיט.לאג(1, טיילער: 2)\n")
        T0104.expectCodeLines(file, "\u{05F4}קיט.log(1, separator: 2)\n")
        #expect(!T0120.rewrittenRows(file).contains { $0.hasPrefix("module") })
    }
}
