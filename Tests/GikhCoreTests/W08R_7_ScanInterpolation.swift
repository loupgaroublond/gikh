// Task 0116, F10 item 9: `gikh lexicon --scan` reads the code inside string interpolations
// (TL §5.3: every name with a Latin letter in Mode B code). Mode B writes interpolation `/(…)`. No locked W08 fixture holds an
// interpolation, so a scanner that skipped them would pass the 95 tests. The text of a string
// literal itself (`und`, `x`, `y`, `z`) is not code and is not reported.

import Foundation
import Testing
import GikhCore

@Suite struct W08R_7_ScanInterpolation {

    @Test func namesInsideInterpolationsAreReportedAndStringTextIsNot() throws {
        let text = "לאז א = \"/(qux) und /(zap.quux)\"\nלאז ב = \"x/(foo.bar(\"y\"))z\"\n"
        let names = try UntranslatedNameScanner.scan(text, file: "src/i.gikh", keywords: try W08_2_Scan.keywords())
        let expected = [
            "src/i.gikh:1:12: qux",
            "src/i.gikh:1:23: zap",
            "src/i.gikh:1:27: quux",
            "src/i.gikh:2:13: foo",
            "src/i.gikh:2:17: bar",
        ]
        #expect(names.count == expected.count, "\(names.map(\.text))")
        for (name, line) in zip(names, expected) { expectTextBytes(name.text, line, "scan line") }
    }
}
