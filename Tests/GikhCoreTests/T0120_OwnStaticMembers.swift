// Task 0120, finding F3, the part within one file (evidence/W04/0104-review.md §3 F3, probe e3;
// D-0080 item 1): the `enum-case-pattern` rule counts an own `static` (or `class`) member named N
// like an own enum case named N, so `.N` in a pattern stays Yiddish. As for own cases, the skip
// is by name for the whole file (coarse, documented in docs/b-to-c.md §4.7). The cross-file part
// of F3 needs the target-wide set: Tests/Fixtures/T0120/held/T0120_TargetDeclarations.swift.txt.
// Rules: evidence/W09/btoc-tests-report.md §7.

import Testing
import GikhCore

@Suite struct T0120_OwnStaticMembers {

    static let modeB = """
        סטרוקטור ״ריכטונג {
            סטאטיש לאז האריזאנטאל = ״ריכטונג()
            סטאטיש פונקציע אויבן() -> ״ריכטונג { ״ריכטונג() }
        }
        פונקציע פ(_ ד: ״ריכטונג, _ א: ״אקס, _ ב: ״ראנד) {
            וועקסל ד {
            פאל .האריזאנטאל: ברעכן
            שטאנדארט: ברעכן
            }
            וועקסל ב {
            פאל .אויבן: ברעכן
            שטאנדארט: ברעכן
            }
            וועקסל א {
            פאל .ווערטיקאל: ברעכן
            שטאנדארט: ברעכן
            }
        }

        """

    @Test func ownStaticMembersStayYiddishInPatternsAndOtherCasesAreRewritten() throws {
        let file = try T0120.transpile(Self.modeB)
        T0104.expectCodeLines(
            file,
            """
            struct ״ריכטונג {
                static let האריזאנטאל = ״ריכטונג()
                static func אויבן() -> ״ריכטונג { ״ריכטונג() }
            }
            func פ(_ ד: ״ריכטונג, _ א: ״אקס, _ ב: ״ראנד) {
                switch ד {
                case .האריזאנטאל: break
                default: break
                }
                switch ב {
                case .אויבן: break
                default: break
                }
                switch א {
                case .vertical: break
                default: break
                }
            }

            """)
        #expect(T0120.rewrittenRows(file) == [T0120.row(.fallback, 16, 11, 15, 10, "vertical", "ווערטיקאל")])
        try T0104.expectRoundTrip(Self.modeB, dictionaries: try T0120.dictionaries())
    }

    @Test func anInstanceMemberOfThatNameDoesNotCount() throws {
        // Only `static`/`class` members can be named by `.N` in a pattern over their type.
        let file = try T0120.transpile(
            """
            סטרוקטור ״ריכטונג {
                בייטל האריזאנטאל = 0
            }
            פונקציע פ(_ א: ״אקס) {
                וועקסל א {
                פאל .האריזאנטאל: ברעכן
                שטאנדארט: ברעכן
                }
            }

            """)
        #expect(T0120.rewrittenRows(file) == [T0120.row(.fallback, 7, 11, 6, 10, "horizontal", "האריזאנטאל")])
    }
}
