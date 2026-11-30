// Task 0124 / D-0085 (D-0082 item 1 amends D-0071 item 6): an `override` or `required init` of a
// manifest member with the `override` context, whose differing label has no separate internal name,
// gets the English label inserted before the Yiddish one; the Yiddish stays as the internal name.
// Here the base name does not change (an initializer), so the insertion is the only rewrite. Each
// inserted label has one `fallback` source-map entry with an empty Mode B text at the position of
// the token it precedes (D-0082 item 2), and C→B removes it with the space after it.
// Fixture: Tests/Fixtures/T0104/manifest.yaml (Kit.View init(frame:) = (ראם:), init(coder:) = (קאדירער:)).

import Testing
import GikhCore

@Suite struct T0124_OverrideInsertedLabel {

    static let modeB = """
        קלאס ״צווייטער: ״בליק {
            איבערשרייב אנהייב(ראם: Int) {}
            פארלאנגט אנהייב(קאדירער: Int) {}
        }

        """

    @Test func anInitializerLabelWithoutInternalNameGetsTheEnglishLabelInserted() throws {
        let file = try T0104.transpile(Self.modeB)
        T0104.expectCodeLines(
            file,
            """
            class ״צווייטער: ״בליק {
                override init(frame ראם: Int) {}
                required init(coder קאדירער: Int) {}
            }

            """)
        #expect(T0104.fallbackRows(file) == [
            T0104.row(3, 19, 2, 23, "frame", ""),
            T0104.row(4, 19, 3, 21, "coder", ""),
        ])
    }

    @Test func cToBRemovesTheInsertedLabels() throws {
        try T0104.expectRoundTrip(Self.modeB)
    }
}
