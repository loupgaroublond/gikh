// Task 0104 / fallback task 0093: B→C writes the English name in an `override` (and a `required
// init`) of a manifest member with the `override` context (docs/bibliotek-generator.md §10, §16.1
// item 4). The rule these tests pin is stated in evidence/W04/0104-tests-report.md, "Fallback
// rules"; in short:
//  * a `func`, `var` or `init` declared directly in the member block of a class or extension (also
//    inside `#if`), carrying `override` (an `init` also `required`), whose Yiddish signature equals
//    a manifest entry of the same kind with the `override` context;
//  * the entry is the one in the namespace of the class's first inherited type (when that is a
//    manifest type), otherwise the only English signature all candidates share, otherwise none;
//  * not when the file also declares that signature without `override`/`required`;
//  * the base name and every argument label that differs are written in English; where the
//    parameter has no separate internal name, the English label is inserted before the Yiddish
//    one, which stays as the internal name (D-0082 item 1, D-0085);
//  * every rewritten token gets a `fallback` source-map entry, an inserted label one with an empty
//    Mode B text at the position of the token it precedes (D-0082 item 2); C→B gives Mode B back.

import Testing
import GikhCore

@Suite struct T0104_OverrideFallback {

    @Test func theFixtureGivesTheExpectedModeC() throws {
        let file = try T0104.transpile(try T0104.text("override.gikh"))
        T0104.expectCodeLines(file, try T0104.text("override.expected"))
    }

    @Test func everyRewrittenTokenHasAFallbackEntry() throws {
        let file = try T0104.transpile(try T0104.text("override.gikh"))
        let rows = [
            T0104.row(3, 19, 2, 24, "draw", "צייכן"),
            T0104.row(4, 19, 3, 24, "move", "רוק"),
            T0104.row(4, 24, 3, 28, "to", "צו"),
            T0104.row(5, 19, 4, 24, "update", "דערהיינטיק"),
            T0104.row(7, 19, 6, 23, "frame", "ראם"),
            T0104.row(8, 19, 7, 21, "coder", "קאדירער"),
            T0104.row(13, 18, 12, 22, "isEditable", "איז־רעדאקטירבאר"),
            T0104.row(15, 19, 14, 24, "draw", "צייכן"),
            T0104.row(18, 19, 17, 24, "refresh", "דערהיינטיק"),
            T0104.row(21, 19, 20, 24, "move", "רוק"),
            T0104.row(21, 24, 20, 28, "to", ""),
        ]
        #expect(T0104.fallbackRows(file) == rows)
    }

    @Test func cToBGivesBackTheModeBText() throws {
        try T0104.expectRoundTrip(try T0104.text("override.gikh"))
    }

    @Test func anOverrideInAnExtensionUsesTheOnlyEnglishTheCandidatesShare() throws {
        let file = try T0104.transpile(
            """
            פארלענגערונג ״מיין־בליק {
                איבערשרייב פונקציע רוק(צו ציל: Int) {}
                איבערשרייב פונקציע דערהיינטיק() {}
            }

            """)
        T0104.expectCodeLines(
            file,
            """
            extension ״מיין־בליק {
                override func move(to ציל: Int) {}
                override func דערהיינטיק() {}
            }

            """)
    }

    @Test func aSignatureTheFileDeclaresWithoutOverrideIsTheProgramsOwn() throws {
        let file = try T0104.transpile(
            """
            קלאס ״באזע {
                פונקציע דערהיינטיק() {}
            }
            קלאס ״קינד: ״באזע {
                איבערשרייב פונקציע דערהיינטיק() {}
            }
            קלאס ״אנדער: ״בליק {
                איבערשרייב פונקציע צייכן(_ ר: Int) {}
            }

            """)
        T0104.expectCodeLines(
            file,
            """
            class ״באזע {
                func דערהיינטיק() {}
            }
            class ״קינד: ״באזע {
                override func דערהיינטיק() {}
            }
            class ״אנדער: ״בליק {
                override func draw(_ ר: Int) {}
            }

            """)
    }

    @Test func membersInsideIfConfigAreRenamedButNestedTypesAndLocalsAreNot() throws {
        let file = try T0104.transpile(
            """
            קלאס ״א: ״בליק {
            #if DEBUG
                איבערשרייב פונקציע צייכן(_ ר: Int) {}
            #endif
                פונקציע ג() {
                    לאז צייכן = 1
                }
            }

            """)
        T0104.expectCodeLines(
            file,
            """
            class ״א: ״בליק {
            #if DEBUG
                override func draw(_ ר: Int) {}
            #endif
                func ג() {
                    let צייכן = 1
                }
            }

            """)
    }

    @Test func referencesAndCallsAreNotRenamed() throws {
        let file = try T0104.transpile(
            """
            פונקציע פ(_ ב: ״בליק) {
                ב.צייכן(1)
                ב.רוק(צו: 2)
            }

            """)
        T0104.expectCodeLines(
            file,
            """
            func פ(_ ב: ״בליק) {
                ב.צייכן(1)
                ב.רוק(צו: 2)
            }

            """)
    }

    @Test func withoutAManifestNothingIsRenamed() throws {
        let modeB = try T0104.text("override.gikh")
        let none = ModeCDictionaries(keywords: try T0104.keywords(), fallbacks: try FallbackTable(entries: []))
        let file = try T0104.transpile(modeB, dictionaries: none)
        #expect(T0104.fallbackRows(file).isEmpty)
    }
}
