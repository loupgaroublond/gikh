# Task 0184: a reviewed known-differences list for resolution parity (W09x.11, W09b.12)

Workspace `t0184`, parent `d4795e49` (D-0167 merged). Nothing locked is changed in a commit; the lock change is
proposed under `evidence/W09/0184-proposed-lock-change/`. `python3 -I scripts/testlock.py verify`:
`lock: 1320 locked file(s) verified`, before and after.

## Summary

- All 36 differing lines and both W09b.12 items are classified against both SIL files (section 2).
- **23 lines are of a listable kind** (OPTIONAL, AUTO-LOC, LINE, OBJC-INIT, BRIDGE, WITNESS-DISPATCH) and are listed.
- **7 lines (charts) and the 2 W09b.12 items are an artefact of the helper's name reader**, not of Mode C: an own
  name declared as the second name of a `let` list (`let city: City, month: Date`) or as a generic parameter
  (`SectionCard<Content: View>`) is not read as declared, so its translation is not joined to it. Fixed by a
  two-line-of-intent helper rule in the same proposed lock change, with fixtures showing a planted difference
  on such a line is still reported.
- **6 lines were FINDINGS** (no listable kind): the forwarded autoclosure of the `Dictionary` default subscript (cli 1,
  charts 1), the CGPoint initialiser reached through `Double` (swiftui 3), the key path `\.צאָל` (charts 1, task 0169).
  None changes what the apps do (reproduced); the key path can change behaviour in other programs.
- **Rulings of the orchestrator (tentative, for DECISIONS.md with the lock change; section 7):** FORWARDED-AUTOCLOSURE
  and CGFLOAT-DOUBLE become listable kinds and their 5 lines are listed; the KEYPATH line stays unlisted until task
  0169; rules N1 and N2 are accepted; the self-test keeps the ID W09.14.
- Trial with the amended patch (scratch copy): **W09a.11, W09b.11, W09d.11, W09e.11, W09b.12, W09.14 PASS; W09c.11
  FAIL with exactly one unlisted line (WeatherStore:74, KEYPATH)**; nothing stale, nothing changed.

## 1. The six checks at the parent

`NO_COLOR=1 GIKH_MODE_A_DIR=<main checkout>/.mode-a scripts/check.sh --only <ID>`, one at a time, each under a
time limit (a Python wrapper); `GIKH_EVIDENCE_OUT` outside the tree, and the work directory (both modes' sources,
canonical and raw SIL) copied to scratch on exit through `W09_CLEANUP_EXTRA`, so that every line could be read in
the SIL. Outputs: `evidence/W09/0184-parity/<check>/` (`check.log` the runner's lines, `full.log` the check's log,
the helper's report).

| check | result | differing |
|---|---|---|
| W09a.11 cli | FAIL | 13 lines |
| W09b.11 swiftui | FAIL | 3 lines |
| W09c.11 charts | FAIL | 11 lines |
| W09d.11 swiftdata | FAIL | 1 line |
| W09e.11 viewer | FAIL | 8 lines |
| W09b.12 swiftui | FAIL | 2 items: the conformance `SectionCard<Content>: View` "only in Mode A" and `SectionCard<״אינהאַלט>: View` "only in Mode C" |

## 2. Classification of the 38 items

"A ⊆ C" means every reference Mode A makes on the line is also made by Mode C on it (only Mode C has extra ones).
Every claim below was checked in the kept SIL (instructions at the line, both modes) unless it says otherwise.
Reproductions: `evidence/W09/0184-repro/main.swift` (built against the workspace's library) and `output.txt`.

### cli (13): 12 listed, 1 finding

| # | line | Mode A | Mode C | kind | why it cannot change behaviour |
|---|---|---|---|---|---|
| 1 | Commands:145 `formatter.locale = Locale(identifier: "yi")` | (A ⊆ C) | +2 `.none`, +4 `.some` | OPTIONAL | the wrapper property is `Locale?` where the original is `Locale!`: C wraps the new `Locale` in `.some`, switches (the `.none` branch is dead) and bridges, then the same `#DateFormatter.locale!setter.foreign` with the same value |
| 2 | Commands:146 `formatter.timeZone = …` | (A ⊆ C) | +1 `.none`, +4 `.some` | OPTIONAL | as 1, `TimeZone` |
| 3 | FileLoader:17 `String(data:encoding:)` | (A ⊆ C) | +1 `.none`, +3 `.some` | OPTIONAL | the same failable `String.init(data:encoding:)` (same function refs in both modes); the wrapper passes the Optional result on through memory |
| 4–6 | FileLoader:27, 31, 37 (`createDirectory`, `try? removeItem`, `copyItem`) | `#ObjCBool._value`, `#Bool._value`, `_convertNSErrorToError` at `loc *` (skipped) | the same three with a plain location | AUTO-LOC | the same Objective-C method; the error conversion exists in both (checked: A has it at `loc *` on each line) |
| 7 | FileLoader:47 `contentsOfDirectory(` | — | `URL._bridgeToObjectiveC`, 2 `.none`, 1 `.some`, `_convertNSErrorToError` | LINE + OPTIONAL + AUTO-LOC | the bridge of `at:` (A: line 48) and the `nil` of `includingPropertiesForKeys:` (A: line 49) sit on the call's line in C; one more `.none`/`.some` is the wrapper's Optional parameters; the error conversion is `loc *` in A |
| 8 | FileLoader:48 `at: folder,` | `URL._bridgeToObjectiveC` | — | LINE | on line 47 in C |
| 9 | FileLoader:49 `includingPropertiesForKeys: nil,` | `.none` | — | LINE | on line 47 in C |
| 10 | PageFetcher:20 `URL(string:)`, `.scheme != nil` | (A ⊆ C) | +1 `.none`, +4 `.some` | OPTIONAL | the same `URL.init(string:)`, `URL.scheme.getter`, `String.==` in both |
| 11 | PageFetcher:27 `String(data:encoding:)` | (A ⊆ C) | +1 `.none`, +3 `.some` | OPTIONAL | as 3 |
| 12 | TextStatistics:45 `$0.count` on a `Substring` | `Collection.count.getter` | `Substring._slice`, `Slice` indices, `Substring.distance(from:to:)` | WITNESS-DISPATCH | the library's `Collection.צאָל` calls the requirement; for `Substring` the witness is devirtualised and inlined. Repro R4: equal on every word of a mixed string |
| 13 | TextStatistics:72 `result[item, default: 0] += 1` | — | `implicit closure #1 in (extension):Dictionary.subscript.modify` | **FINDING** (FORWARDED-AUTOCLOSURE) | see 3.1 |

### swiftui (3): 3 findings

| # | line | Mode A | Mode C | kind |
|---|---|---|---|---|
| 14–16 | Styling:101, 102, 104 `CGPoint(x: bounds.midX, y: bounds.minY)` | (A ⊆ C) | 2 × `#CGFloat.native` each | **FINDING** (CGFLOAT-DOUBLE), 3.2 |

### charts (11): 2 listed, 7 helper artefact, 2 findings

| # | line | Mode A | Mode C | kind | why |
|---|---|---|---|---|---|
| 17–23 | ComparisonScreen:19, :29, HeatMapScreen:11, Models:76, WeatherStore:64, :68, :70 | `#MonthlyAverage.month`, `MonthKey.month`, `init(city:month:…)` | the same with `חודש` | OWN-NAME (helper) | `let city: City, month: Date`: the helper reads only the first name of a `let` list as declared (review M3), so `month` is never joined to `חודש`. The app's own declaration, the same in both modes. Removed by rule N1 (section 4) |
| 24 | WeatherStore:49 `(values.min() ?? 0).rounded(.down)` | `Double.sign.getter`, `FloatingPointSign` cases, 5 × `Double._value` | `_assertionFailure` | WITNESS-DISPATCH | `.אָפּגעקײַלעכט` is the library's `FloatingPoint` wrapper: C reaches `Double`'s rounding through the `FloatingPoint` witness, A binds statically. Both inline the same body (`int_floor`/`int_ceil`/`_roundSlowPath` switch, checked); in the witness's serialized body `Double.sign` is inlined (bit 63, and the unreachable trap of `FloatingPointSign(rawValue:)!`, which is the `_assertionFailure`). Repro R2: 114 roundings (19 values incl. ±0, NaNs, a signalling NaN, subnormal, infinities × 6 rules), bit-identical |
| 25 | WeatherStore:50 `.rounded(.up)` | as 24 | as 24 | WITNESS-DISPATCH | as 24 |
| 26 | WeatherStore:74 `.mapValues(\.count)` | `Array.count.getter`, `key path getter for Array.count` | the same for `(extension):Array.count` (the wrapper `Array.צאָל`) | **FINDING** (KEYPATH, task 0169) | 3.3 |
| 27 | WeatherStore:75 `counts[$0, default: 0]` | — | `implicit closure #1 in (extension):Dictionary.subscript.getter` | **FINDING** (FORWARDED-AUTOCLOSURE) | 3.1 |

### swiftdata (1): 1 listed

| # | line | Mode A | Mode C | kind | why |
|---|---|---|---|---|---|
| 28 | BookEditorView:20 `.tag(Author?.some(author))` | (A ⊆ C) | +1 `.some` | OPTIONAL | the generic wrapper `Optional.עפּעס` builds the value in memory (`init_enum_data_addr` + `inject_enum_addr`); A uses one `enum`. Same `View.tag(_:includeOptional:)`, `Text.init`, `Author.name` |

### viewer (8): 8 listed

| # | line | Mode A | Mode C | kind | why |
|---|---|---|---|---|---|
| 29 | FileTree:24 `try? FileManager.default.contentsOfDirectory(` | — | `URL` and `Array` `_bridgeToObjectiveC`, 1 `.none`, 2 `.some`, `_convertNSErrorToError` | LINE + OPTIONAL + AUTO-LOC | as cli 7 (arguments on lines 25, 26; the conversion `loc *` in A, checked) |
| 30 | FileTree:25 `at: folder,` | `URL._bridgeToObjectiveC` | — | LINE | on line 24 in C |
| 31 | FileTree:26 `includingPropertiesForKeys: [.isDirectoryKey],` | `.some`, `Array._bridgeToObjectiveC` | — | LINE | on line 24 in C |
| 32 | SourceDocument:22 `String(data:encoding:)` | (A ⊆ C) | +1 `.none`, +3 `.some` | OPTIONAL | as cli 3 |
| 33 | SourceDocument:29 `FileWrapper(regularFileWithContents:)` | `NSFileWrapper.__allocating_init(regularFileWithContents:)` | `#FileWrapper.init!initializer.foreign`, `Data._bridgeToObjectiveC` | OBJC-INIT | C is `alloc_ref_dynamic [objc]` of the same metatype plus the same Objective-C initialiser. Repro R6: same class, same contents |
| 34 | SourceTextView:72 `NSMutableAttributedString(string:attributes:)` | `NSMutableAttributedString.__allocating_init(string:attributes:)` | `#NSAttributedString.init!initializer.foreign`, `String`/`Dictionary` `_bridgeToObjectiveC` | OBJC-INIT | the wrapper is declared on `NSAttributedString` and called with the `NSMutableAttributedString` metatype: it allocates that class and sends the same `initWithString:attributes:`. Repro R6: both `NSConcreteMutableAttributedString`, equal |
| 35 | SourceTextView:79 `addAttribute(.foregroundColor, value: color(…), …)` | — | `_bridgeAnythingToObjectiveC` | BRIDGE | the wrapper's `value` is `Any`; for a class instance (`NSColor`) the bridge returns the same object |
| 36 | SourceTextView:81 `addAttribute(.font, value: bold, …)` | — | `_bridgeAnythingToObjectiveC` | BRIDGE | as 35 (`NSFont`) |

### W09b.12 swiftui (2 items, one cause)

| # | item | kind | why |
|---|---|---|---|
| 37 | `<Content where Content : View> SectionCard<Content>: View` "exists only in Mode A" | GENERIC-PARAM (helper) | the same conformance: C's table is `<״אינהאַלט where ״אינהאַלט : View> ״אָפּטײל־קאַרטל<״אינהאַלט>: View`, with the same four entries (`_makeView`, `_makeViewList`, `_viewListCount`, `body.getter`, all the conformance's own witness thunks) and the same associated type (the opaque `body`). The helper joins the app's own names but does not read a generic parameter as declared, so `Content` and `״אינהאַלט` stay apart and the header differs. Nothing is missing in Mode C. Removed by rule N2 |
| 38 | `<״אינהאַלט …> SectionCard<״אינהאַלט>: View` "exists only in Mode C" | GENERIC-PARAM (helper) | the other side of 37 |

Totals as first classified: listed 23 lines (cli 12, charts 2, swiftdata 1, viewer 8); helper artefact 7 lines + 2
witness items; findings 6 lines. After the rulings (section 7): listed 28 lines (cli 13, swiftui 3, charts 3,
swiftdata 1, viewer 8); helper artefact as before; unlisted 1 line (charts WeatherStore:74).

## 3. Findings

### 3.1 FORWARDED-AUTOCLOSURE: cli TextStatistics:72, charts WeatherStore:75

The wrapper subscript `subscript(_ key: Key, געװײנטלעך defaultValue: @autoclosure () -> Value)` forwards with
`self[key, default: defaultValue()]` in `get`, `set` and (since task 0158) `_modify`. The original's `default:` is
itself an `@autoclosure`, so the forwarding creates a new closure `{ defaultValue() }`; after inlining, Mode C has a
reference to that closure (`implicit closure #1 in (extension):Dictionary.subscript.modify` / `.getter`) that Mode A
does not have. The original reached is the same (`Dictionary.subscript(_:default:).modify` / getter, on both sides of
the comparison). Task 0158's concern (the default evaluated twice under `+=`) is gone: the wrapper now yields the
original's storage.

Reproduction R1 (`evidence/W09/0184-repro`): `d["a", default: zero()] += 1` twice, `d["x", …] += 1` on a present key,
then two reads; English and Yiddish both give the same dictionary, the same read value and **2** calls of the default
(once per missing key, never for a present one): lazy and once, as the original.

Not a listable kind (task 0184's kinds), so not listed. Options, for a decision: (a) add the kind
`FORWARDED-AUTOCLOSURE` to `known_differences.py`'s KINDS (one line of the lock change) and list the 2 lines; (b) a
helper rule: leave out a reference to `implicit closure #N in` a **library** declaration (an `(extension)` one, not
the app's) — it is the body of an `@autoclosure` that only forwards; it would hide a wrapper that forwards to
*another* closure, which the original's own reference would still show. Recommendation: (a), the review is one round
and (b) widens what the helper ignores for every app.

### 3.2 CGFLOAT-DOUBLE: swiftui Styling:101, 102, 104

`ק״ג־פּונקט(איקס: bounds.midX, איגרעק: bounds.minY)` with `CGFloat` arguments. The library has two such wrappers:
`init(איקס: Int, איגרעק: Int)` (CoreGraphics) and `init(איקס: Double, איגרעק: Double)` (Foundation, forwarding to
`CGPoint.init(x: Double, y: Double)`); there is none for the memberwise `init(x: CGFloat, y: CGFloat)`. So Mode C
converts each `CGFloat` to `Double` (the implicit CGFloat↔Double conversion, `struct_extract #CGFloat.native`) and
reaches **another initialiser** than Mode A, which calls the memberwise one. Both are inlined, so the only visible
trace is `#CGFloat.native`. `CGFloat.NativeType` is `Double` on every 64-bit platform, and the conversion is a field
projection with no arithmetic.

Reproduction R3: 81 points from 9 `CGFloat` values (±0, 1/3, NaN, a signalling-NaN payload, ±∞, the least nonzero
and the greatest finite) built both ways: bit-identical; `CGFloat.NativeType == Double`: true.

Not a listable kind; a declaration difference (same value). Options: (a) the generator also wraps the memberwise
initialiser with `CGFloat` parameters (then the `CGFloat` call reaches what Mode A reaches and the lines vanish:
the end state of task 0185); (b) a new kind on the list. Recommendation: (a), a generator task; until then W09b.11
fails on these 3 lines.

### 3.3 KEYPATH: charts WeatherStore:74 `\.צאָל`

`.מאַפּירן־װערטן(\.צאָל)`: the key path names the wrapper property `Array.צאָל`, not `Array.count`. This is the known
limit of D-0127 item 5 (the root is not written and the app declares its own `count`), tracked by **task 0169**.
Here it is applied as a function, so the values are equal (repro R5: values equal), but it **is another key path**
(R5: `\[Int].count == \[Int].צאָל` is false): an API that inspects key paths would see a library computed property.
It can change behaviour in other programs, so it is not listed (and KEYPATH is not a listable kind). W09c.11 fails
on it until task 0169 closes it.

## 4. The design (proposed lock change)

`evidence/W09/0184-proposed-lock-change/lock-change.patch`, applies to `d4795e49` with `git apply` (checked with
`git apply --check` in the workspace, and applied to a copy of `scripts/`: the result is identical to the trial
tree). Not applied here. 42 files, all under `scripts/`:

| file | what |
|---|---|
| `scripts/examples/known_differences.py` (new) | reads a list, matches it against the differences, prints LISTED / UNLISTED / CHANGED / STALE / MALFORMED; also `check <report> <Mode A dir> <list>` standalone |
| `scripts/examples/known-differences/<app>.txt` (new, 5) | the lists: cli 13 entries, swiftui 3, charts 3, swiftdata 1, viewer 8 (copies in `known-differences/` next to the patch) |
| `scripts/examples/sil_parity.py` | `--known <list>` (resolution only); rules N1 and N2 in `declared_names`; the final line says how many lines were listed |
| `scripts/examples/parity.sh` | passes `--known scripts/examples/known-differences/$APP.txt` for W09x.11; a missing list fails the check; the pass line says "except N lines that the reviewed known-differences list names exactly" |
| `scripts/checks/W09a.11.sh` … `W09e.11.sh` | the `# name:` line says "except the lines its reviewed known-differences list names exactly" |
| `scripts/examples/known_differences_selftest.py`, `scripts/examples/fixtures/` (new) | the tests (below) |
| `scripts/checks/W09.14.sh` (new) | runs the self-test from `check.sh` (the ID `W09.14` is a proposal; the orchestrator assigns it) |

**Where the lists live.** Under `scripts/`, so they are locked: every change to a list, including task 0185's
removals, is a lock change and is reviewed. The alternative (`Examples/<app>/`) would let a list grow without review.

**Line identity.** File stem + the text of the Mode A line (stripped, inner white space made one space) + which
occurrence of that text in the file (`occurrence:`, default 1). The `at: <stem>:<line>` number is informational: an
edit elsewhere moves the line and the entry still matches (a NOTE says so); an edit of the line itself makes the
entry STALE and the line UNLISTED, so a person looks at it again. The Mode A text is used because Mode A is what
the check regenerates and it reads as Swift.

**Entry.** `at:`, `text:`, optional `occurrence:`, one `A: <KIND>: <reference>` / `C: <KIND>: <reference>` row per
reference of the line's "Mode A only" / "Mode C only" (as the report prints it, repeated as often as it occurs),
`reason:` (required). The kind is per reference, because one line can hold several kinds (cli FileLoader:47 is LINE +
OPTIONAL + AUTO-LOC). Only the kinds of task 0184 may be written (OPTIONAL, BRIDGE, AUTO-LOC, LINE, OBJC-INIT,
WITNESS-DISPATCH, STATIC-ON-CONCRETE) and, by the rulings, FORWARDED-AUTOCLOSURE and CGFLOAT-DOUBLE; another kind
(KEYPATH among them) is MALFORMED, so a new kind needs a lock change of
`known_differences.py`.

**What fails.** UNLISTED (a differing line no entry names), CHANGED (an entry's references are not exactly the
line's: a Mode C reference that changed to something else, one gone, one added), STALE (an entry whose line does not
differ, or no longer exists), MALFORMED (unreadable or missing list, unknown field or kind, no `text:`, no reference,
no reason, two entries for one line, a bad `at:`). All are printed, each on its own line, before the summary
`known differences: N differing lines, L listed (references by kind: …), U unlisted, C changed; S stale entries`.
Every differing line is still printed in full, listed or not.

**W09x.12** gets no list: after rule N2 nothing differs, and a missing conformance stays a failure. `--known` is
refused in witness mode.

**Rules N1 and N2 (step 4: a rule where it is trivial).** In `declared_names`: N1, every further name of a `let`/`var`
list on the declaration's line (`, name:` or `, name =` at bracket depth 0); N2, every generic parameter of a
declaration (`struct S<Content: View>`, `func f<T, U>`). These are what review M3 meant by "the names the app
declares"; they only add names to the alignment, which joins an English name with the Yiddish word at the same place
on the same line, so they cannot hide a reference to another declaration (fixture: planted differences on such lines
are still reported). Added names, against the unpatched helper, for the five apps: cli `Element`; swiftui `Content`,
`Value`; charts `date`, `month`; swiftdata `Item`; viewer none; no name lost (checked by running both versions'
`declared_names` on every Mode A file). Effect: charts 11 → 4 lines, W09b.12 2 → 0; the other apps unchanged.
For OWN-NAME and GENERIC-PARAM a list entry would have been the less honest choice: the difference is in the
helper's reading, not in Mode C, and the entry would have to be renewed whenever the app uses `month` on a new line.
For the inlining artefacts (P5) I prefer the list, as the lead asked: each P5 rule widens what the helper ignores for
every app.

**Tests (written first).** `known_differences_selftest.py`, 27 cases:
part 1 (Python only, a fixed report of differences against `fixtures/known-differences/`): (c) exact list passes;
(c) exact list passes after three unrelated lines moved every listed line (identity holds, NOTE printed); (c) the two
kinds of the rulings are listable; (c) an empty
list passes when nothing differs; (a) one line unlisted fails; (a) empty list with differences fails; (b) a stale
entry for a line that does not differ, and one for a line that does not exist, fail; (d) a listed line whose Mode C
references changed (a `.some` where the list says `.none`) fails; (e) seven malformed lists and a missing list fail.
Part 2 (compiles `fixtures/parity-rules/{a,c,c-planted}` to canonical SIL with `xcrun swiftc`, the flags of
`parity.sh`, no library, and runs `sil_parity.py`): own names of a `let` list and a generic parameter, and (regression)
the names of `case a, b, c`, are not differences in resolution or witness mode; planted differences on lines that use
those names are still reported (`String.count` → `String.utf8.count`, an added `hashValue`), and a planted missing
conformance with a translated generic parameter is still reported; with `--known`: exact list passes and says so,
(a) unlisted, (b) stale (the planted list against the clean Mode C), (d) changed, (e) malformed fail, an empty list
with no differences passes, and `--known` in witness mode is refused.

Red: the self-test against the unpatched `scripts/examples` (test files added only): **26 of 27 cases fail**; the
one that passes is the planted missing conformance (the unpatched helper reports it too, as it should). Green with
the patch: **27 of 27**. While writing N2 I first broke the `case a, b` reader (a block moved into the wrong branch);
the trial showed swiftdata at 10 unlisted lines, the regression case was added, and it fails on that broken version
(checked) and passes on the patch.

## 5. Trial (after the rulings)

`evidence/W09/0184-proposed-lock-change/trial.log` and `trial/<ID>/` (full logs and reports). A scratch copy of the
workspace with the amended patch applied by `git apply`, a throw-away git repository so that `check.sh` can
fingerprint it, `.build` cloned and rebuilt (`swift build -Xswiftc -warnings-as-errors`: complete); each check as
in step 1. LOCK and LOCK-AFTER fail there by construction (locked files changed, manifest not updated). The patch
applied to a copy of the workspace's `scripts/` gives exactly the trial's `scripts/` (`diff -r`).

| check | before | with the patch | differing | listed | unlisted | changed | stale |
|---|---|---|---|---|---|---|---|
| W09a.11 cli | FAIL 13 | **PASS** | 13 | 13 | 0 | 0 | 0 |
| W09b.11 swiftui | FAIL 3 | **PASS** | 3 | 3 | 0 | 0 | 0 |
| W09c.11 charts | FAIL 11 | **FAIL** | 4 (N1 removes 7) | 3 | 1 (WeatherStore:74, KEYPATH) | 0 | 0 |
| W09d.11 swiftdata | FAIL 1 | **PASS** | 1 | 1 | 0 | 0 | 0 |
| W09e.11 viewer | FAIL 8 | **PASS** | 8 | 8 | 0 | 0 | 0 |
| W09b.12 swiftui | FAIL 2 | **PASS** | 0 (N2) | — | — | — | — |
| W09.14 (self-test) | — | **PASS** | 27/27 cases | | | | |

This is the result the orchestrator expected. Also on the real viewer report (`known_differences.py check`): the
proposed list exit 0; with one entry removed UNLISTED, exit 1; with an entry added for an equal line STALE, exit 1;
with one `.none` of FileTree:24 written as `.some` CHANGED, exit 1.

(First trial, before the rulings: W09a.11 1 unlisted, W09b.11 3 unlisted, W09c.11 2 unlisted, the others as above.)

## 6. Not verified, incidents

- The patched checks ran in a scratch copy, not through the orchestrator's lock commit; `Tests/tests.lock` is not
  updated by the patch.
- Claims about why the stdlib's witness body has `Double.sign` inlined (serialized after optimisation) and why the
  wrapper's `_modify` creates a closure are read from the SIL, not from the compiler's or the stdlib's sources.
  The behaviour claims rest on the reproductions, which test values, not proofs.
- `docs/w09-test-plan.md` §2.2 is corrected in its own commit (ruling 5) to say what W09x.11 now requires; it
  describes the requirement as of the lock change, which is not applied yet.
- No command was refused. No unexplained failure (nothing under `evidence/spurious/`). One scratch `__pycache__`
  (from my own import of the module outside the check) was deleted; the patch contains none.

## 7. Rulings and the amendment

The orchestrator's rulings on this report (tentative; they go into DECISIONS.md with the lock change):

1. FORWARDED-AUTOCLOSURE becomes a listable kind (the default runs once and lazily in both modes). Listed: cli
   TextStatistics:72, charts WeatherStore:75, each reason naming reproduction R1.
2. CGFLOAT-DOUBLE becomes a listable kind for now (bit-identical results). Listed: swiftui Styling:101, 102, 104,
   each reason naming R3 and the follow-up (a CGFloat wrapper in the generator, a task the orchestrator files).
3. KEYPATH (charts WeatherStore:74) stays unlisted; W09c.11 fails until task 0169.
4. Rules N1 and N2 are accepted as part of this lock change.
5. The self-test keeps the ID W09.14; `docs/w09-test-plan.md` §2.2 is corrected in a separate commit.

Amendment: `KINDS` in `known_differences.py` gains the two kinds (its header says why KEYPATH is not one); the lists of
cli, swiftui and charts gain the 5 entries; the self-test gains the case "(c) the two kinds of the rulings are
listable" (fixtures `report-newkinds.txt`, `newkinds.txt`); the KEYPATH malformed case stays and still fails.
Patch, list copies, trial log and trial outputs are regenerated.
