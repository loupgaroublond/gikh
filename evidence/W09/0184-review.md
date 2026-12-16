# Independent review of the proposed lock change of task 0184 (known-differences lists for W09x.11)

Reviewer: independent (wrote none of task 0184). Workspace `t0184`, a new change on `youzvymt`. The patch
`evidence/W09/0184-proposed-lock-change/lock-change.patch` was applied in the working copy with `git apply` (clean,
42 files, the five lists byte-identical to the copies next to the patch), never committed, and removed with
`jj restore Tests scripts`: `jj diff --stat Tests scripts` is empty at the end. Scratch work only under the job's
`tmp/rev-0184/`, deleted at the end. No command was refused; no unexplained failure (nothing under
`evidence/spurious/`).

## Findings (most severe first)

**F1 (BLOCKING, small fix). Rule N1 can let a wrong own member on a `let a: A, b: B` line pass: the check passes wrongly
where the unpatched check fails.** The name alignment joins an English name and the Yiddish word at the same place on
the same line when the English name is declared by the app. If Mode C names the *other* member of a `let` list
(`r.שטאָט` where Mode A has `r.month`), N1 now declares `month`, so `month`, `city`, `שטאָט` and `חודש` end in one class.
`normalize()` maps both of Mode A's names to one representative and the difference disappears. The helper prints
"one class holds several English names (a difference between them cannot be seen)" and **passes**, because a merged
class whose English names are all declared is only a note (the review M3 exemption).
Reproduced with a three-line app (`struct Reading { let city: Int, month: Int }`, `func pick(_ r: Reading) -> Int { r.month }`,
Mode C `r.שטאָט`), compiled to canonical SIL with the flags of `parity.sh`:
unpatched helper **exit 1** (`Main:2: Mode A only #Reading.month, Mode C only #Reading.city`); patched helper **exit 0**.
The same hole already exists for names declared by separate `let`s (unpatched helper, `let city: Int; let month: Int`:
exit 0), so the cause is the M3 exemption, not the N1 reading itself; but N1 and N2 widen the set of names it covers,
and with a reviewed list in place an unreviewed pass on a printed note is no longer defensible.
Fix (the corrected diff below): every class with several English names is an alignment problem, so the check fails.
**No result of the five apps changes:** none of the eight runs prints a merged class (cli, swiftui, charts, swiftdata,
viewer resolution; swiftui witness), checked with the fix applied: W09a/b/d/e.11 pass with 13/3/1/8 listed, W09c.11 fails
on WeatherStore:74 only, W09b.12 passes. A self-test case with this fixture is added (28 → 29 cases with F2).

**F2 (note, test gap; fixed in the same diff). W09.14 does not test a CHANGED Mode A side.** The mutation "CHANGED
compares only the Mode C references" survives all 27 cases. The helper itself is right (`+only_a != +e.a or +only_c != +e.c`).
Added case: `changed-a.txt` (Main:12 listed with another Mode A reference); it kills that mutation.

**F3 (note). The kind of a row is not tied to its reference.** `KINDS` makes `KEYPATH` (or any unknown label) MALFORMED,
but `C: OPTIONAL: Swift._bridgeAnythingToObjectiveC…` is accepted (tried on the real viewer report: exit 0). So "KEYPATH
is not listable" is enforced by this review and by future reviews of the lists, not by the mechanism: an entry with the
key path's references under another label would pass. Acceptable because every list change is a lock change; a
per-kind reference pattern (e.g. OPTIONAL rows only `#Optional.none/some!enumelt`) would make it mechanical. Not required.

**F4 (note). Identity by text moves an entry to another line with the same text and the same references, silently
except for a NOTE.** A difference moved from line L to an identical-text line inserted above L (and gone from L) passes
(O3 below). The references are exactly the listed ones and the text is the same, so the entry's reason holds unless it
depends on the types of names on that line (e.g. BRIDGE's "a class instance"). Every other occurrence shift fails
(O1, O2, O4). Accepted design; noted.

**F5 (note). The self-test's N1/N2 plants are on references unrelated to the joined names** (`.utf8.count`, `.hashValue`).
They show that N1/N2 do not hide *other* references on such lines, not that the joined name cannot absorb a wrong name;
F1's fixture covers that. The mutations "N1 adds every token of a `let` line" and "N2 adds every word inside `<…>`"
survive W09.14, and also change no result of the five apps (declared names e.g. viewer 161 → 288, still no merged
class, the same differing lines): over-declaring is harmless as long as F1's fix makes a merged class fail.

**F6 (note). CGFLOAT-DOUBLE is visible only through `#CGFloat.native`**: Mode A's memberwise `CGPoint.init` leaves no
reference at all (inlined to `struct`), so the check cannot see *which* initialiser either mode reached; the entry's
reason rests on the reproductions. Confirmed in the SIL of Styling:101 (A: `Path.move(to:)`, `CGRect.midX`, `minY`; C: the
same plus 2 × `#CGFloat.native`).

## The 28 entries

Every entry was reproduced exactly: the patched checks print `LISTED` only when the line's "Mode A only" and "Mode C only"
multisets equal the entry's, and all 28 were LISTED with 0 changed and 0 stale (runs below). Behaviour: for each kind at
least one entry was checked by a program of my own (`main.swift` against the workspace's debug library objects, built
`-Onone` and `-O`, both: **0 differences**), different values from the lane's repro.

| app | entry | kind | judgement | how checked |
|---|---|---|---|---|
| cli | Commands:145 `formatter.locale = …` | OPTIONAL | holds | B-OPT: `DateFormatter` locale/timeZone set through `.לאָקאַל`/`.צײַט־זאָנע` vs original, `.full`/`.long` output equal, read back equal |
| cli | Commands:146 `formatter.timeZone = …` | OPTIONAL | holds | B-OPT, incl. a nil `TimeZone(secondsFromGMT: 1_000_000)` assigned both ways (reset the same) |
| cli | FileLoader:17 `String(data:encoding:)` | OPTIONAL | holds | B-OPT: 5 data (valid, invalid UTF-8, empty, BOM) × 2 encodings equal |
| cli | FileLoader:27 `createDirectory` | AUTO-LOC | holds | SIL: A has `#ObjCBool._value`, `#Bool._value`, `_convertNSErrorToError` at `loc *` on the line, C the same three plainly; B-LOC: error domain/code equal (directory over a file; existing dir without intermediates) |
| cli | FileLoader:31 `try? removeItem` | AUTO-LOC | holds | as above (SIL); B-LOC missing item: same error; `try?` success both |
| cli | FileLoader:37 `copyItem` | AUTO-LOC | holds | as above (SIL); B-LOC: copy onto itself same error, copy ok same contents |
| cli | FileLoader:47 `contentsOfDirectory(` | LINE+OPTIONAL+AUTO-LOC | holds | the LINE rows equal A's rows of :48 and :49 (multiset); `_convertNSErrorToError` at `loc *` in A on :47 (SIL); B-LINE: nil keys + `.skipsHiddenFiles` equal listing, failing call same error |
| cli | FileLoader:48 `at: folder,` | LINE | holds | the other side of :47 |
| cli | FileLoader:49 `includingPropertiesForKeys: nil,` | LINE | holds | the other side of :47 |
| cli | PageFetcher:20 `URL(string:)`, `.scheme != nil` | OPTIONAL | holds | B-OPT: 8 strings (valid, empty, spaces, unclosed IPv6, mailto, relative): URLs and `scheme != nil` equal |
| cli | PageFetcher:27 `String(data:encoding:)` | OPTIONAL | holds | as FileLoader:17 |
| cli | TextStatistics:45 `$0.count` on Substring | WITNESS-DISPATCH | holds | B-WD: 642 substrings of a string with combining marks, flags, ZWJ family, CRLF, Hebrew points, U+FDFD: `count == צאָל` |
| cli | TextStatistics:72 `result[item, default: 0] += 1` | FORWARDED-AUTOCLOSURE | holds | B-FA: `+=`, `.append` (modify), read, set; the default runs lazily and the same number of times (6) in the same places, same dictionaries |
| swiftui | Styling:101, :102, :104 `CGPoint(x:y:)` from CGFloat | CGFLOAT-DOUBLE | hold (F6) | B-CG: 100 000 random 64-bit patterns (NaN payloads included) as CGFloat, both ways: bit-identical |
| charts | WeatherStore:49 `.rounded(.down)` | WITNESS-DISPATCH | holds | B-WD: 50 000 random bit patterns × 6 rules plus k·2^e (k ∈ {0.5, 1.5, 0.49999999999999994, 2.5}, e ∈ −60…60, ±) × 6 rules = 305 808 roundings, bit-identical |
| charts | WeatherStore:50 `.rounded(.up)` | WITNESS-DISPATCH | holds | as :49 |
| charts | WeatherStore:75 `counts[$0, default: 0]` (getter) | FORWARDED-AUTOCLOSURE | holds | B-FA (getter on missing and present key) |
| swiftdata | BookEditorView:20 `Author?.some(author)` | OPTIONAL | holds | B-OPT: `Optional<NSObject>.עפּעס(x)` is `.some` of the same object |
| viewer | FileTree:24 `contentsOfDirectory(` | LINE+OPTIONAL+AUTO-LOC | holds | LINE rows equal A's rows of :25 and :26; `_convertNSErrorToError` at `loc *` in A on :24 (SIL); B-LINE with `[.isDirectoryKey]`: same entries, same `isDirectory` values |
| viewer | FileTree:25 `at: folder,` | LINE | holds | other side of :24 |
| viewer | FileTree:26 `includingPropertiesForKeys: [.isDirectoryKey],` | LINE | holds | other side of :24 |
| viewer | SourceDocument:22 `String(data:encoding:)` | OPTIONAL | holds | as cli FileLoader:17 |
| viewer | SourceDocument:29 `FileWrapper(regularFileWithContents:)` | OBJC-INIT | holds | B-OBJC: empty and binary data: same class, same contents, both regular files |
| viewer | SourceTextView:72 `NSMutableAttributedString(string:attributes:)` | OBJC-INIT | holds | B-OBJC: Hebrew + Latin string, three attributes; same class, still mutable (append), equal |
| viewer | SourceTextView:79 `addAttribute(.foregroundColor, …)` | BRIDGE | holds | B-BR: the stored attribute is the identical `NSColor` object (`===`), strings equal |
| viewer | SourceTextView:81 `addAttribute(.font, …)` | BRIDGE | holds | B-BR: the identical `NSFont` object |

No entry leaves a list. The unlisted charts WeatherStore:74 (KEYPATH) is correctly left out (ruling 3).

## The mechanism (real viewer report, `sil_parity.py --known` rerun on the kept work directory)

| test | result |
|---|---|
| T1 a new BRIDGE reference on SourceTextView:80 (a listed kind, another line) | FAIL, UNLISTED SourceTextView:80 |
| T1b the listed BRIDGE reference twice on :79 | FAIL, CHANGED :79 |
| T2 :79's Mode C reference changed to a third declaration (`print`) | FAIL, CHANGED :79 |
| T2b one `.some` of SourceDocument:22 made `.none` | FAIL, CHANGED |
| T4 entry for an existing line that does not differ / a line that does not exist / occurrence 2 of a single line | FAIL, STALE (+ UNLISTED for the last) |
| T5 duplicate entry (same `at:`; and with another `at:` number) | FAIL, MALFORMED "name the same line" |
| T5 unknown kind `BRIDGING`, kind `KEYPATH`, lower-case kind, empty `reason:`, `reason:` of blanks, missing file | FAIL, MALFORMED each |
| T6 a reference under a wrong but listable label | PASS (F3) |
| O1 identical-text line inserted above :81, not differing | FAIL: UNLISTED :82, STALE :81 |
| O2 the inserted line differs the same way as :81 | FAIL: UNLISTED :82 |
| O3 the difference moves to the inserted identical line, :81 no longer differs | PASS with a NOTE (F4) |
| O4 an identical-text line below, also differing | FAIL: UNLISTED :90 |

Matching is by exact reference strings (multisets); nothing is matched by a pattern. `parity.sh` fails when the list file
is missing. W09x.12 checks are unchanged; `--known` in witness mode exits 2.

**N1/N2 on the real apps:** the unpatched and the patched helper run on the same kept SIL of all five apps: the only
difference is charts' 7 lines ComparisonScreen:19, :29, HeatMapScreen:11, Models:76, WeatherStore:64, :68, :70, each
of which differed only by `month`/`חודש` (own member and initialiser label); every other line's differences are
identical. Plants in charts' real Mode C SIL: `#״חודשלעך־דורכשניט.חודש` → `.דורכשניט` on ComparisonScreen:19, and
`חודש` → `שטאָט` on HeatMapScreen:11: both UNLISTED (exit 1). But a wrong name in Mode C's *source* is hidden (F1).

**W09b.12 with N2:** Mode A and Mode C each have 33 witness tables of module App with the same protocols (View 12,
Equatable 5, Hashable 5, Identifiable 4, and one each of Animatable, App, CaseIterable, Observable, RawRepresentable,
Shape, ViewModifier); SectionCard's table has the same 2 associated and 4 method entries in both. No conformance is
missing in Mode C; the pass comes from N2 joining `Content` with `״אינהאַלט`.

## Mutations of the patched helper (each killed by W09.14?)

| mutation | W09.14 |
|---|---|
| M1 drop STALE | killed (2 cases) |
| M2 drop CHANGED | killed (2) |
| M2b CHANGED compares only Mode C | **survived** (F2; killed by the added case) |
| M2c CHANGED compares sets, not counts | killed (1) |
| M3 ignore the occurrence index (entry side) | killed (5) |
| M3b ignore the occurrence index (Mode A side) | killed (3) |
| M4 accept an unknown kind | killed (2) |
| M5 accept an empty reason | killed (1) |
| M6 drop UNLISTED | killed (3) |
| M7 drop the duplicate-entry check | killed (1) |
| M8 N1 adds every token of a `let` line | **survived** (F5; also no change on the five apps) |
| M8b every word of a file is declared | killed (2) |
| M9 N2 adds every word inside `<…>` | **survived** (F5; also no change on the five apps) |
| M10 `--known` accepted in witness mode | killed (1) |
| M11 the list's problems dropped in `sil_parity.py` | killed (4) |
| M12 KEYPATH added to KINDS | killed (1) |
| M13 a missing list not MALFORMED | killed (1) |
| M14 Mode A text not normalised | killed (6) |

Every mutation run in a scratch copy of `scripts/examples`, deleted after.

## What I ran (with the patch applied in the working copy)

`NO_COLOR=1 GIKH_MODE_A_DIR=<main checkout>/.mode-a scripts/check.sh --only <ID>`, one at a time, foreground, each under
a Python time limit, `GIKH_EVIDENCE_OUT` and `TMPDIR` in scratch, the work directory kept through `W09_CLEANUP_EXTRA`:

| check | result | differing / listed / unlisted / changed / stale |
|---|---|---|
| W09a.11 cli | PASS | 13 / 13 / 0 / 0 / 0 |
| W09b.11 swiftui | PASS | 3 / 3 / 0 / 0 / 0 |
| W09c.11 charts | FAIL (expected) | 4 / 3 / 1 (WeatherStore:74) / 0 / 0 |
| W09d.11 swiftdata | PASS | 1 / 1 / 0 / 0 / 0 |
| W09e.11 viewer | PASS (2 min 44 s) | 8 / 8 / 0 / 0 / 0 |
| W09b.12 swiftui | PASS | 33 tables, 137 entries |
| W09.14 | PASS | 27 / 27 (29 / 29 with the corrected diff) |

In every run LOCK, LOCK-PINNED and LOCK-AFTER FAIL (84 problems: the patch is not in `Tests/tests.lock`): by
construction, not counted. After the corrected diff (applied on top, helper only, no rebuild needed) the five apps' kept
SIL gave the same results as above.

## Corrected diff (on top of `lock-change.patch`)

```diff
diff -ruN orig/scripts/examples/fixtures/known-differences/changed-a.txt scripts/examples/fixtures/known-differences/changed-a.txt
--- orig/scripts/examples/fixtures/known-differences/changed-a.txt
+++ scripts/examples/fixtures/known-differences/changed-a.txt
@@ -0,0 +1,20 @@
+# (d) Main:12 listed with another Mode A reference: CHANGED, FAIL
+at: Main:5
+text: formatter.locale = Locale(identifier: "yi")
+C: OPTIONAL: #Optional.none!enumelt
+C: OPTIONAL: #Optional.some!enumelt
+C: OPTIONAL: #Optional.some!enumelt
+reason: the wrapper property is Locale?; the same initialiser and setter are reached
+
+at: Main:6
+text:     try? FileManager.default.removeItem(at: URL(fileURLWithPath: name))
+C: AUTO-LOC: #Bool._value
+C: AUTO-LOC: Foundation._convertNSErrorToError(__C.NSError?) -> Swift.Error
+reason: the error conversion is at `loc *` in Mode A
+
+at: Main:12
+text: formatter.locale = Locale(identifier: "yi")
+occurrence: 3
+A: WITNESS-DISPATCH: (extension):Swift.Collection.isEmpty.getter : Swift.Bool
+C: WITNESS-DISPATCH: Swift.Substring.distance(from: Swift.String.Index, to: Swift.String.Index) -> Swift.Int
+reason: the third line with this text (a fixture: the identity counts identical lines)
diff -ruN orig/scripts/examples/fixtures/parity-rules/swap/a/Main.swift scripts/examples/fixtures/parity-rules/swap/a/Main.swift
--- orig/scripts/examples/fixtures/parity-rules/swap/a/Main.swift
+++ scripts/examples/fixtures/parity-rules/swap/a/Main.swift
@@ -0,0 +1,3 @@
+struct Reading { let city: Int, month: Int }
+func pick(_ r: Reading) -> Int { r.month }
+func use() -> Int { pick(Reading(city: 1, month: 2)) }
diff -ruN orig/scripts/examples/fixtures/parity-rules/swap/c/Main.swift scripts/examples/fixtures/parity-rules/swap/c/Main.swift
--- orig/scripts/examples/fixtures/parity-rules/swap/c/Main.swift
+++ scripts/examples/fixtures/parity-rules/swap/c/Main.swift
@@ -0,0 +1,3 @@
+struct ״לײענונג { let שטאָט: Int, חודש: Int }
+func קלײַבן(_ r: ״לײענונג) -> Int { r.שטאָט }
+func ניצן() -> Int { קלײַבן(״לײענונג(שטאָט: 1, חודש: 2)) }
diff -ruN orig/scripts/examples/known_differences_selftest.py scripts/examples/known_differences_selftest.py
--- orig/scripts/examples/known_differences_selftest.py
+++ scripts/examples/known_differences_selftest.py
@@ -50,6 +50,8 @@
        ["STALE Main:11", "no longer differs", "STALE Main:40", "no longer exists in Mode A", "2 entries of the known-differences list are stale"])
 expect("(d) a listed line whose Mode C reference changed fails", kd("report.txt", "mode-a", "changed.txt"), 1,
        ["CHANGED Main:5:", "Mode C only, not listed: #Optional.some!enumelt", "listed for Mode C, gone: #Optional.none!enumelt"])
+expect("(d) a listed line whose Mode A reference changed fails", kd("report.txt", "mode-a", "changed-a.txt"), 1,
+       ["CHANGED Main:12:", "Mode A only, not listed: (extension):Swift.Collection.count.getter", "listed for Mode A, gone: (extension):Swift.Collection.isEmpty.getter"])
 for f, needle in [("malformed-kind.txt", "unknown kind KEYPATH"), ("malformed-reason.txt", "gives no reason"),
                   ("malformed-norefs.txt", "lists no reference"), ("malformed-field.txt", "unknown field `kinds:`"),
                   ("malformed-duplicate.txt", "name the same line"), ("malformed-at.txt", "`at:` wants"),
@@ -98,6 +100,10 @@
            ["MALFORMED", "the known-differences list is malformed"])
     expect("--known, an empty list and nothing differs: passes", sp("resolution", "c", c, "--known", os.path.join(L, "empty.txt")), 0,
            ["Mode C resolves every reference as Mode A does"])
+    sa, sc = sil(os.path.join(P, "swap", "a"), "SA"), sil(os.path.join(P, "swap", "c"), "SC")
+    expect("a Mode C that names another own member of a `let` list fails (one class, two English names)",
+           ["python3", "-I", SP, "resolution", os.path.join(P, "swap", "a"), sa, os.path.join(P, "swap", "c"), sc, rep, "1"], 1,
+           ["one Yiddish name stands for several English names the app declares"])
     expect("--known is refused by the witness comparison", sp("witness", "c", c, "--known", os.path.join(L, "empty.txt")), 2,
            ["--known is read by the resolution comparison only"])
 finally:
diff -ruN orig/scripts/examples/sil_parity.py scripts/examples/sil_parity.py
--- orig/scripts/examples/sil_parity.py
+++ scripts/examples/sil_parity.py
@@ -216,6 +216,8 @@
     say("  one class holds several English names (a difference between them cannot be seen): %s" % " ".join(m))
     if not all(w in declared for w in english):
         alignment_problems.append("one Yiddish name stands for several English names %s, not all declared by the app" % english)
+    else:   # task 0184 review: N1/N2 declare more names; a wrong own name must not pass unseen
+        alignment_problems.append("one Yiddish name stands for several English names the app declares %s: a difference between them cannot be seen" % english)
 
 def sub_idents(text, fn):
     """Replaces every identifier of a demangled name (Swift's word characters and $)."""
```

No entry leaves a list. After applying it, W09.14 has 29 cases.

## Appendix: the behaviour program

Built from the workspace root as `xcrun swiftc -Onone|-O -sdk <macOS SDK> -swift-version 6 -I .build/debug main.swift .build/debug/{״גיך,״יסוד,״גיך־ו״י,״קערן־גראַפֿיק,״אַפּ־כּלים,ביבליאָטעק}.o`; output of both builds:

```
autoclosure trace: [(key: 1, value: [1, 1]), (key: 2, value: [2, 2]), (key: 3, value: [3])] [7] [1, 1] [(key: "x", value: 12), (key: "y", value: 11), (key: "z", value: 5)] calls=6 ["0", "1", "1", "2"]
substrings 642, roundings 305808, points 100000; differences: 0
```

```swift
import _גיך
import _יסוד
import _אַפּ_כּלים
import _קערן_גראַפֿיק
import AppKit
import Foundation
import CoreGraphics

nonisolated(unsafe) var bad = 0
func check(_ kind: String, _ what: String, _ ok: Bool) { if !ok { bad += 1; print("DIFF \(kind): \(what)") } }

// OPTIONAL: DateFormatter.locale / timeZone setters through the wrapper (Locale? vs Locale!), read back
let f1 = DateFormatter(), f2 = DateFormatter()
f1.locale = Locale(identifier: "he_IL"); f2.לאָקאַל = Locale(identifier: "he_IL")
f1.timeZone = TimeZone(secondsFromGMT: -3600 * 5); f2.צײַט־זאָנע = TimeZone(secondsFromGMT: -3600 * 5)
f1.dateStyle = .full; f2.dateStyle = .full; f1.timeStyle = .long; f2.timeStyle = .long
let when = Date(timeIntervalSince1970: 1_700_000_000.25)
check("OPTIONAL", "formatter output", f1.string(from: when) == f2.string(from: when))
check("OPTIONAL", "locale read back", f1.locale == f2.locale && f1.timeZone == f2.timeZone)
// a nil timeZone (invalid offset): the original gets nil through Locale!/TimeZone! in both
let tzBadA = TimeZone(secondsFromGMT: 1_000_000), tzBadC = TimeZone(secondsFromGMT: 1_000_000)
f1.timeZone = tzBadA; f2.צײַט־זאָנע = tzBadC
check("OPTIONAL", "nil timeZone reset to default", f1.timeZone == f2.timeZone)
// String(data:encoding:) on valid, invalid and empty data, other encodings
let datas: [Data] = [Data("שלום e\u{301}".utf8), Data([0xff, 0xfe, 0x41]), Data(), Data([0xC3, 0x28]), Data([0xEF,0xBB,0xBF,0x41])]
for d in datas {
    check("OPTIONAL", "String(data:) \(Array(d))", String(data: d, encoding: .utf8) == String(data: d, encoding: .וטף8))
    check("OPTIONAL", "String(data:) ascii \(Array(d))", String(data: d, encoding: .ascii) == String(data: d, encoding: .ascii))
}
// URL(string:) and .scheme on valid, invalid, relative, empty
for s in ["https://example.org/a?b#c", "", "not a url", "relative/path", "mailto:x@y", "http://[::1", "a b", "file:///tmp/x y"] {
    let a = URL(string: s), c = URL(שטריקל: s)
    check("OPTIONAL", "URL(string: \(s))", a == c && (a?.scheme != nil) == (c?.שיטה != nil))
}
// Optional.some through the generic wrapper
let o1: NSObject? = Optional.some(NSObject()), o2: NSObject? = Optional<NSObject>.עפּעס(o1!)
check("OPTIONAL", "Optional.some identity", o2 != nil && Optional<NSObject>.עפּעס(o1!)! === o1!)

// AUTO-LOC: the error path of createDirectory/removeItem/copyItem through the wrappers
let fm = FileManager.default
let base = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("rev0184-\(getpid())")
try? fm.removeItem(at: base); try! fm.createDirectory(at: base, withIntermediateDirectories: true)
let file = base.appendingPathComponent("f"); try! Data("x".utf8).write(to: file)
func err(_ body: () throws -> Void) -> String { do { try body(); return "ok" } catch let e as NSError { return "\(e.domain) \(e.code)" } }
check("AUTO-LOC", "createDirectory over a file", err { try fm.createDirectory(at: file.appendingPathComponent("d"), withIntermediateDirectories: true) } == err { try fm.באַשאַפֿן־אָרדנער(בײַ: file.appendingPathComponent("d"), מיט־צװישנדיק־אָרדנערס: true) })
check("AUTO-LOC", "createDirectory existing, no intermediates", err { try fm.createDirectory(at: base, withIntermediateDirectories: false) } == err { try fm.באַשאַפֿן־אָרדנער(בײַ: base, מיט־צװישנדיק־אָרדנערס: false) })
check("AUTO-LOC", "removeItem missing", err { try fm.removeItem(at: base.appendingPathComponent("nope")) } == err { try fm.אַװעקנעמען־זאַך(בײַ: base.appendingPathComponent("nope")) })
check("AUTO-LOC", "copyItem onto existing", err { try fm.copyItem(at: file, to: file) } == err { try fm.קאָפּירן־זאַך(בײַ: file, צו: file) })
let cpA = base.appendingPathComponent("a"), cpC = base.appendingPathComponent("c")
check("AUTO-LOC", "copyItem ok", err { try fm.copyItem(at: file, to: cpA) } == err { try fm.קאָפּירן־זאַך(בײַ: file, צו: cpC) } && (try? Data(contentsOf: cpA)) == (try? Data(contentsOf: cpC)))
check("AUTO-LOC", "try? removeItem ok", (try? fm.removeItem(at: cpA)) != nil && (try? fm.אַװעקנעמען־זאַך(בײַ: cpC)) != nil)

// LINE: contentsOfDirectory with nil / [.isDirectoryKey] and options, ok and failing
try! fm.createDirectory(at: base.appendingPathComponent("sub"), withIntermediateDirectories: true)
try! Data().write(to: base.appendingPathComponent(".hidden"))
let la = try! fm.contentsOfDirectory(at: base, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]).map(\.path).sorted()
let lc = try! fm.אינהאַלטן־פֿונעם־אָרדנער(בײַ: base, אַרײַנגערעכנט־אײגנשאַפֿטן־פֿאַר־שליסלען: nil, אָפּציעס: [.איבערשפּרינגט־פֿאַרבאָרגן־טעקעס]).map(\.path).sorted()
check("LINE", "contentsOfDirectory nil keys", la == lc)
let ka = (try? fm.contentsOfDirectory(at: base, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]))?.map { "\($0.path) \(String(describing: try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory))" }.sorted()
let kc = (try? fm.אינהאַלטן־פֿונעם־אָרדנער(בײַ: base, אַרײַנגערעכנט־אײגנשאַפֿטן־פֿאַר־שליסלען: [.איז־אָרדנער־שליסל], אָפּציעס: [.איבערשפּרינגט־פֿאַרבאָרגן־טעקעס]))?.map { "\($0.path) \(String(describing: try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory))" }.sorted()
check("LINE", "contentsOfDirectory isDirectoryKey", ka == kc && ka != nil)
check("LINE", "contentsOfDirectory missing", err { _ = try fm.contentsOfDirectory(at: file, includingPropertiesForKeys: nil, options: []) } == err { _ = try fm.אינהאַלטן־פֿונעם־אָרדנער(בײַ: file, אַרײַנגערעכנט־אײגנשאַפֿטן־פֿאַר־שליסלען: nil, אָפּציעס: []) })
try? fm.removeItem(at: base)

// WITNESS-DISPATCH: Substring count over many grapheme shapes; rounded over random bit patterns
let text = "a\u{301}b 🇮🇱🇺🇸 👨‍👩‍👧 \r\n x\u{300}\u{301}\u{302} יִדיש ﷽ " + String(repeating: "é", count: 40)
var n4 = 0
for i in text.indices { for j in text[i...].indices.prefix(12) { let sub = text[i..<j]; n4 += 1; check("WITNESS-DISPATCH", "count \(sub.debugDescription)", sub.count == sub.צאָל) } }
var rng = SystemRandomNumberGenerator(); var n2 = 0
let rules: [FloatingPointRoundingRule] = [.toNearestOrAwayFromZero, .toNearestOrEven, .up, .down, .towardZero, .awayFromZero]
for _ in 0..<50_000 { let v = Double(bitPattern: rng.next()); for r in rules { n2 += 1; if v.rounded(r).bitPattern != v.אָפּגעקײַלעכט(r).bitPattern { check("WITNESS-DISPATCH", "rounded \(v) \(r)", false) } } }
for e in -60...60 { for k in [0.5, 1.5, 0.49999999999999994, 2.5] { let v = k * pow(2.0, Double(e)); for s in [v, -v] { for r in rules { n2 += 1; check("WITNESS-DISPATCH", "rounded \(s) \(r)", s.rounded(r).bitPattern == s.אָפּגעקײַלעכט(r).bitPattern) } } } }

// FORWARDED-AUTOCLOSURE: laziness and count of the default, in get, modify (+=, append) and set
nonisolated(unsafe) var calls = 0
func dflt<T>(_ v: T) -> T { calls += 1; return v }
func trace(_ yi: Bool) -> String {
    calls = 0; var d: [Int: [Int]] = [1: [1]]; var log: [String] = []
    for k in [1, 2, 2, 3] {
        if yi { d[k, געװײנטלעך: dflt([])].append(k); log.append("\(calls)") } else { d[k, default: dflt([])].append(k); log.append("\(calls)") }
    }
    let r = yi ? d[9, געװײנטלעך: dflt([7])] : d[9, default: dflt([7])]
    let r2 = yi ? d[1, געװײנטלעך: dflt([7])] : d[1, default: dflt([7])]
    var e: [String: Int] = [:]
    for w in ["x", "y", "x"] { if yi { e[w, געװײנטלעך: dflt(10)] += 1 } else { e[w, default: dflt(10)] += 1 } }
    if yi { e["z", געװײנטלעך: dflt(0)] = 5 } else { e["z", default: dflt(0)] = 5 }
    return "\(d.sorted { $0.key < $1.key }) \(r) \(r2) \(e.sorted { $0.key < $1.key }) calls=\(calls) \(log)"
}
let tA = trace(false), tC = trace(true)
check("FORWARDED-AUTOCLOSURE", "\(tA) vs \(tC)", tA == tC)
print("autoclosure trace:", tA)

// CGFLOAT-DOUBLE: CGPoint from random CGFloat bit patterns
var n3 = 0
for _ in 0..<100_000 { let a = CGFloat(Double(bitPattern: rng.next())), b = CGFloat(Double(bitPattern: rng.next())); n3 += 1
    let p = CGPoint(x: a, y: b), q = CGPoint(איקס: a, איגרעק: b)
    if p.x.native.bitPattern != q.x.native.bitPattern || p.y.native.bitPattern != q.y.native.bitPattern { check("CGFLOAT-DOUBLE", "\(a) \(b)", false) } }

// OBJC-INIT: subclass metatype through the base-class wrapper; mutate afterwards; FileWrapper
let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 13), .foregroundColor: NSColor.red, .kern: 1.5]
let mA = NSMutableAttributedString(string: "שלום world", attributes: attrs)
let mC = NSMutableAttributedString(שטריקל: "שלום world", אַטריבוטן: attrs)
check("OBJC-INIT", "class", type(of: mA) == type(of: mC))
mA.append(NSAttributedString(string: "!")); mC.append(NSAttributedString(string: "!"))
check("OBJC-INIT", "mutable and equal", mA.isEqual(to: mC) && mC.length == mA.length)
for d in [Data(), Data([0, 1, 2, 255])] {
    let fA = FileWrapper(regularFileWithContents: d), fC = FileWrapper(רעגולער־טעקע־מיט־אינהאַלטן: d)
    check("OBJC-INIT", "FileWrapper \(Array(d))", type(of: fA) == type(of: fC) && fA.regularFileContents == fC.regularFileContents && fA.isRegularFile && fC.isRegularFile)
}

// BRIDGE: addAttribute with an object value: the very same object is stored
let color = NSColor(srgbRed: 0.1, green: 0.2, blue: 0.3, alpha: 1), font = NSFont.boldSystemFont(ofSize: 14)
let bA = NSMutableAttributedString(string: "abcdef"), bC = NSMutableAttributedString(string: "abcdef")
bA.addAttribute(.foregroundColor, value: color, range: NSRange(location: 1, length: 3))
bC.צולײגן־אַטריבוט(.פֿאָרגרונט־קאָליר, װערט: color, אינטערװאַל: NSRange(location: 1, length: 3))
bA.addAttribute(.font, value: font, range: NSRange(location: 0, length: 2))
bC.צולײגן־אַטריבוט(.שריפֿט, װערט: font, אינטערװאַל: NSRange(location: 0, length: 2))
check("BRIDGE", "same objects stored", (bC.attribute(.foregroundColor, at: 2, effectiveRange: nil) as AnyObject) === color && (bC.attribute(.font, at: 1, effectiveRange: nil) as AnyObject) === font && bA.isEqual(to: bC))

print("substrings \(n4), roundings \(n2), points \(n3); differences: \(bad)")
```

VERDICT: APPROVE WITH CHANGES
