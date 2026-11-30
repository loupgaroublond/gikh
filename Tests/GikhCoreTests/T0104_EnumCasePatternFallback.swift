// Task 0104 / fallback task 0094: B→C writes the English case name in `case` patterns over
// manifest enums (docs/bibliotek-generator.md §10, §16.1 item 4). The rule these tests pin is stated
// in evidence/W04/0104-tests-report.md, "Fallback rules"; in short:
//  * patterns are those of `switch` cases, `if`/`guard`/`while case` conditions and `for case`;
//  * inside a pattern, a case reference is `.N`, `T.N`, or either as the callee of a payload pattern
//    `.N(…)`, also inside tuples, payloads and `let`/`var` binding patterns;
//  * `T.N` with T a manifest type: the entry for N in T's namespace with the `enum-case-pattern`
//    context; `.N`: all such case entries named N (base name), rewritten only when they share one
//    English base name;
//  * not when the file declares an enum case named N itself;
//  * only the case's base name is written in English (a payload label is left as written);
//  * expressions outside patterns (`== .N`, `= .N`) are not rewritten;
//  * every rewritten token gets a `fallback` source-map entry; C→B gives Mode B back.

import Testing
import GikhCore

@Suite struct T0104_EnumCasePatternFallback {

    @Test func theFixtureGivesTheExpectedModeC() throws {
        let file = try T0104.transpile(try T0104.text("enum-case-pattern.gikh"))
        T0104.expectCodeLines(file, try T0104.text("enum-case-pattern.expected"))
    }

    @Test func everyRewrittenTokenHasAFallbackEntry() throws {
        let file = try T0104.transpile(try T0104.text("enum-case-pattern.gikh"))
        // horizontal, vertical, front, top, leading, success, failure, success (for), success and
        // vertical (payload), vertical and top (tuple): twelve tokens.
        #expect(T0104.fallbackRows(file).count == 12, "\(T0104.fallbackRows(file))")
        let file2 = try T0104.transpile("וועקסל א {\nפאל .האריזאנטאל: ברעכן\n}\n")
        #expect(T0104.fallbackRows(file2) == [T0104.row(3, 7, 2, 6, "horizontal", "האריזאנטאל")])
    }

    @Test func cToBGivesBackTheModeBText() throws {
        try T0104.expectRoundTrip(try T0104.text("enum-case-pattern.gikh"))
    }

    @Test func aCaseTheFileDeclaresIsTheProgramsOwn() throws {
        let file = try T0104.transpile(
            """
            רשימה ״מיינס {
                פאל האריזאנטאל
                פאל צווייטנס
            }
            פונקציע פ(_ מ: ״מיינס, _ א: ״אקס) {
                וועקסל מ {
                פאל .האריזאנטאל: ברעכן
                שטאנדארט: ברעכן
                }
                וועקסל א {
                פאל .ווערטיקאל: ברעכן
                שטאנדארט: ברעכן
                }
            }

            """)
        T0104.expectCodeLines(
            file,
            """
            enum ״מיינס {
                case האריזאנטאל
                case צווייטנס
            }
            func פ(_ מ: ״מיינס, _ א: ״אקס) {
                switch מ {
                case .האריזאנטאל: break
                default: break
                }
                switch א {
                case .vertical: break
                default: break
                }
            }

            """)
    }

    @Test func whileCaseAndLetOutsideThePayloadAreRewritten() throws {
        let file = try T0104.transpile(
            """
            פונקציע פ(_ ד: ״אויסגאנג<Int, Int>) {
                ווילאנג פאל .הצלחה(לאז ו) = ד { ברעכן }
                וועקסל ד {
                פאל לאז .הצלחה(ו), לאז .דורכפאל(ו): ברעכן
                }
            }

            """)
        T0104.expectCodeLines(
            file,
            """
            func פ(_ ד: ״אויסגאנג<Int, Int>) {
                while case .success(let ו) = ד { break }
                switch ד {
                case let .success(ו), let .failure(ו): break
                }
            }

            """)
    }

    @Test func aNonManifestTypeQualifierIsLeftAlone() throws {
        let file = try T0104.transpile(
            """
            פונקציע פ(_ א: ״אקס) {
                וועקסל א {
                פאל ״אנדער.ווערטיקאל: ברעכן
                שטאנדארט: ברעכן
                }
            }

            """)
        T0104.expectCodeLines(
            file,
            """
            func פ(_ א: ״אקס) {
                switch א {
                case ״אנדער.ווערטיקאל: break
                default: break
                }
            }

            """)
    }

    @Test func withoutAManifestNothingIsRenamed() throws {
        let modeB = try T0104.text("enum-case-pattern.gikh")
        let none = ModeCDictionaries(keywords: try T0104.keywords(), fallbacks: try FallbackTable(entries: []))
        #expect(T0104.fallbackRows(try T0104.transpile(modeB, dictionaries: none)).isEmpty)
    }
}
