# Task 0169: key-path components that still name the wrapper

Status: implementation done; the lock change is proposed and needs review. See §7 for what is unverified.

## 1. What blocks `W09c.11` today

Baseline at `0de3e9cb` (workspace t0169): `W09c.11` FAIL, one unlisted line, charts `WeatherStore:74`:

```
Mode A only: Swift.Array.count.getter : Swift.Int
Mode A only: key path getter for Swift.Array.count : Swift.Int : [App.WeatherReading]
Mode C only: (extension):Swift.Array.count.getter : Swift.Int
Mode C only: key path getter for (extension):Swift.Array.count : Swift.Int : [App.WeatherReading]
```

Mode B: `״װערטערבוך(גרופּירונג: אָפּלײענונגען(פֿאַר: שטאָט), דורך: /.באַדינג).מאַפּירן־װערטן(/.צאָל)`.

The task's candidate rule (a) is the existing R2 of `docs/b-to-c.md` §4.17: restore when no file of the target
declares the word and every dictionary-2 `var` of that name has one English name. `צאָל` has one original
(`count`: `Swift.Array`, `Swift.Collection`, `Swift.Set`, `Swift.String`), but **charts declares its own
`צאָל`**: `Models.gikh:80`, `struct ״באַדינג־צאָל: ״אידענטיפֿיצירבאַר { let באַדינג: ״באַדינג, צאָל: ״גאַנץ }`
(facts: `declared צאָל`, `own-member var צאָל`). So R2 stands back, rightly by its own terms. The cli is the
same (`TextStatistics.gikh:6`, `באַשטימען צאָל: ״גאַנץ` in `״װאָרט־אָפֿטקײט`; line 44
`װערטער.מאַפּירן(/.צאָל)` on `[Substring]`); W09a.11 passes there because the SIL of that line shows no
difference, although its Mode C names the wrapper `Collection.צאָל`.

### 1.1 A KEYPATH difference hidden in cli (TextStatistics:44)

Asked: does the cli hide the same difference? Yes. Kept SIL of a W09a.11 run (my scratch, not committed):

```
A: %80 = keypath $KeyPath<Substring, Int>, (… id @$sSlsE5countSivg …, getter @$sSlsE5countSivpSsTK …, external #Collection.count<Substring>)   TextStatistics.swift:44:39
C: %86 = keypath $KeyPath<Substring, Int>, (… id @$sSl007___EhcveE009gdbBcubybSivg …, getter @$sSl007___…SivpSsTK …, external #Collection.צאָל<Substring>)   TextStatistics.gikh:44:72
```

Mode A reaches `Collection.count`, the standard library's extension member. Mode C reaches the library's
wrapper `Collection.צאָל`, which is another key path. `sil_parity.py` does not report the line. My reading,
from its header (not traced in its code): it aligns `count`/`צאָל` as one name class (same place on the
line), and both sides are extension members printed as `(extension):Swift.Collection.<class>`, so the module
of the extension (Swift vs ביבליאָטעק) is not compared. In charts the original `Array.count` is not an
extension member, so the `(extension):` prefix differs and the line shows. **Finding for the orchestrator:**
W09x.11 cannot see a key path whose original is itself a protocol-extension member. That is a limit of the
locked helper. I did not change it. The new key-path report (below) lists the line.

## 2. Why no type-free rule closes it soundly (analysis)

- Rule (a) of the task is R2. It stands back for an own `צאָל` (both apps declare one).
- "Restore anyway when every own `צאָל` is a property of a struct/enum whose conformances (manifest, with
  parents) cannot bring `count`" is right-or-loud, not right. Where the key path's root is the program's own
  type (`צאָלן.מאַפּירן(/.צאָל)` over `[״באַדינג־צאָל]`, a plausible program that compiles today), `\.count`
  does not compile. Where a conformance brings a `count` the manifest does not list (the manifest is the
  apps' selection, not the SDK), it silently means another member.
- (b), the root from the call context, needs the generic result type of
  `Dictionary(grouping:by:)` (`[Element]`) carried into `mapValues`: type inference, not a B→C rule.
- The compiler knows: the index store of a Mode C build says whether `\.צאָל` resolved to
  `(extension in ביבליאָטעק):Swift.Array.צאָל` or to the own member. Closing it means a pass over a
  first build (two-phase), outside the per-file B→C step and the plugin model.

The orchestrator's ruling (tentative, for DECISIONS.md): there is no typeless restoring rule, and the
right-or-loud rule is rejected. (1) Report the components (§3). (2)(i) A new listable kind, KEYPATH-AS-FUNCTION,
narrowly defined (§4). (3) A follow-up task for the index-store pass: `tasks/0226-key-path-roots-from-the-index-store.md`
(filed, not started).

## 3. What is done: the components that stay Yiddish are reported (acceptance 1)

Every property component of a key-path literal that stays Yiddish while dictionary 2 has a `var` of that
name is now a `KeyPathWrapperUse` (`ModeCFile.keyPathWrappers`), with a reason (`several-originals`,
`tuple-label`, `own-name`) and the originals. `gikh to-hybrid … --key-path-report <file.tsv>` writes them.
This is not a fallback-report class: that report lists the English tokens of Mode C, and W09x.10 checks it
against a tokenizer, so a Yiddish row would fail it. The fallback reports of the five apps are byte-identical
before and after (compared on my runs).

Per app (to-hybrid with the apps' target facts):

| App | Reported | Lines |
|---|---|---|
| cli | 1 | TextStatistics:44 `/.צאָל` (own-name; the wrapper `Collection.צאָל`, §1.1) |
| swiftui | 0 | |
| charts | 2 | WeatherStore:74 `/.צאָל` (own-name; the wrapper `Array.צאָל`); Models:112 `/.טיטל` (own-name; the own enum's member) |
| swiftdata | 3 | LibraryFilter:61, 62, LibraryStore:16 `/״בוך.טיטל` (tuple-label; the own model's member) |
| viewer | 0 | |

The report is an upper bound: 2 of the 6 really name a wrapper (cli:44, charts:74). The other 4 name own
members, which B→C cannot tell from the text.

Documented: `docs/b-to-c.md` §4.17a (new), §4.17's "Otherwise", limits 5 and 7, §8.5.

Rooted key paths are reported too (swiftdata's three), not only root-less ones. A written root that is an own type
does not tell B→C whether the component is that type's own member or a wrapper it gets through a conformance.

Tests: `Tests/GikhCoreTests/T0169_1_KeyPathWrapperReport.swift`, 10 tests, with `scripts/test-counts/T0169` (10).
They went red by compile failure (the API did not exist) and are green after the implementation.

## 4. The proposed lock change: KEYPATH-AS-FUNCTION (ruling 2(i))

Patch: `evidence/W09/0169-proposed-lock-change/0169-lock-change.patch`. It applies with `git apply` to the head
of this workspace and touches only `scripts/examples/`. After review the orchestrator applies it and re-locks the
10 files (`testlock.py add`).

- `known_differences.py`: the kind `KEYPATH-AS-FUNCTION`, with the ruling's definition in the header comment.
  An entry with such a row is **REFUSED** (a new verdict and a failure) unless the report marks the line
  `key paths: only converted to closures`. `read_closure_only` reads that mark from a report. `verdict` takes
  the set as an optional last argument; when it is absent, every such entry is refused.
- `sil_parity.py` (resolution): `keypaths_by_line` checks every `keypath` instruction of the app's lines in both
  SILs. The only users it accepts are reference counting (`strong_retain/release`, `retain/release_value`,
  `destroy_value`, `debug_value`), a `mark_dependence … on` the key path, and exactly one
  `partial_apply [callee_guaranteed] [on_stack]` of a `function_ref` whose demangled name starts with
  `implicit closure #` (the compiler's key-path-as-function thunk). Any other user counts as a value use: a store,
  a call taking the KeyPath, a conversion, an escaping closure (no `[on_stack]`). A differing line on which every
  key path of both modes is closure-only gets the mark. **So the kind does not rest on review alone (question c):
  the helper refuses it mechanically when a key path on the line is used as a value.** The check is
  conservative. A key path passed to an *escaping* function parameter (no `[on_stack]`) is refused, although
  its identity cannot be observed there either.
- `known-differences/charts.txt`: the entry WeatherStore:74 (2 A rows, 2 C rows), whose reason names R7 and the
  SIL evidence.
- Self-test (`known_differences_selftest.py`, W09.14), three new cases:
  - part 1: the kind is listable on a marked line (`report-keypath.txt`);
  - part 1: the same entry on an unmarked line is REFUSED (`report-keypath-value.txt`);
  - part 2: a compiled made-up app (`fixtures/parity-rules/keypath/{a,c}`). Line 4 passes `\.count` / `\.size`
    to `map` and is marked and LISTED. Line 5 returns the key path as a `KeyPath` value and is REFUSED.

  The existing case "unknown kind KEYPATH" (plain KEYPATH is malformed) is unchanged and still passes.

### 4.1 Evidence for the review

(a) SIL of both modes at charts WeatherStore:74 (kept from my runs; excerpts):

```
A: %23 = keypath $KeyPath<Array<WeatherReading>, Int>, (… id @$sSa5countSivg …, external #Array.count<WeatherReading>)  // users: %60, %36, %35, %27, %26, %25
   %24 = function_ref @…cfu0_   // implicit closure #2 in WeatherStore.conditionCounts(for:)
   strong_retain %23            // id: %25
   %26 = partial_apply [callee_guaranteed] [on_stack] %24(%23)
   %27 = mark_dependence %26 on %23           // user: %30 (try_apply of Dictionary.mapValues)
   strong_release %23 (×3: %35, %36, %60)
   closure body: function_ref @swift_getAtKeyPath; apply … (%0, %9, %3); strong_release %3
C: %23 = keypath $KeyPath<Array<״װעטער־אָפּלײענונג>, Int>, (… id @$sSa007___EhcveE009gdbBcubybSivg …)  // the wrapper Array.צאָל
   %24 = function_ref @…cfu0_; strong_retain %23; %26 = partial_apply [callee_guaranteed] [on_stack] %24(%23); …
   the same pattern, the closure body the same swift_getAtKeyPath
```

In both modes the KeyPath object is handed only to a non-escaping closure that reads through it. `mapValues`
receives the closure, not the key path, and nothing stores or compares it. The patched helper marks the line
(`trial-W09c.11-full.log`: `key paths: only converted to closures`).

(b) Reproduction R7, `evidence/W09/0169-repro/main.swift`, built against this workspace's library (`״גיך.o`).
The charts line written both ways gives the same counts for 500 readings and for 0, 1 and 2, at -Onone and at -O
(`output-Onone.txt`, `output-O.txt`). As values, `\[R].count == \[R].צאָל` is false while the values are equal.
That contrast is why plain KEYPATH stays unlisted.

(c) Mechanical guard: yes. The patch's diffstat is +62 lines in `sil_parity.py` and 39 insertions in `known_differences.py` (6 lines changed across the patch), comments included (described above).

### 4.2 Trial (a scratch copy of this workspace with the patch applied; logs in the proposal directory)

| Check | Result in the trial |
|---|---|
| W09c.11 | PASS: 4 differing lines, 4 listed (FORWARDED-AUTOCLOSURE 1, KEYPATH-AS-FUNCTION 4, WITNESS-DISPATCH 18), 0 stale |
| W09.14 | PASS (all cases, the three new ones included) |
| W09a.11 | PASS: 13/13 listed, 0 stale (unchanged) |
| W09b.11 | PASS: 3/3 listed, 0 stale (unchanged) |
| W09d.11 | PASS: 1/1 listed, 0 stale (unchanged) |
| W09e.11 | PASS: 8/8 listed, 0 stale (unchanged) |

LOCK fails in the trial copy by design (the 10 changed or new files are not re-locked). That is the orchestrator's step.

The hidden cli line (§1.1) stays hidden after the patch. The patch adds no comparison of the extension's module.
cli TextStatistics:44 is only visible through the key-path report. Closing that blind spot of `sil_parity.py` would
be a further lock change, which I did not make.

## 5. Checks (workspace head, without the proposed lock change)

`swift test`: 1329 tests in 190 suites, all pass (`evidence/W09/0169-tests-all.log`). That is the 1319 of the base
plus the 10 of T0169. Each check below was run with `NO_COLOR=1 GIKH_MODE_A_DIR=<main>/.mode-a scripts/check.sh --only <ID>`.

| Check | Before (base 0de3e9cb) | After (workspace head) | With the proposed lock change (trial) |
|---|---|---|---|
| W09c.11 | FAIL (WeatherStore:74 unlisted) | FAIL (the same; B→C output unchanged) | PASS |
| W09a.11 | PASS | PASS | PASS |
| W09b.11 | PASS (0184 lock) | not rerun: B→C output unchanged | PASS |
| W09d.11 | PASS (0184 lock) | not rerun: B→C output unchanged | PASS |
| W09e.11 | PASS (0184 lock) | not rerun: B→C output unchanged | PASS |
| W09a.10–W09e.10 | PASS | PASS (all five; fallback reports byte-identical) | not affected |
| W09a.8 | PASS | PASS | not affected |
| W09c.3 | PASS | PASS | not affected |
| W09.14 | PASS | not rerun (scripts unchanged) | PASS (3 new cases) |
| LOCK | PASS | FAIL: only `Tests/GikhCoreTests/T0169_1_KeyPathWrapperReport.swift` and `scripts/test-counts/T0169` are not locked yet (the orchestrator locks them) | FAIL by design in the trial copy |

The "before" column comes from my baseline runs of W09c.11 and W09a.11. The other "before" entries are the state
the 0184 lock change recorded; I did not rerun them at the base.

Incident (explained, so not in `evidence/spurious/`): a first run of W09e.10 printed PASS and then "this check
changed files in the working tree". I had edited this report and split a commit with jj while the check ran. I
reran it on a clean tree and it passed.

`python3 -I scripts/testlock.py verify` at the head reports 2 problems, both "file is not locked" for the two new
test files above. After the orchestrator locks them, the result should end in "locked file(s) verified". I did
not run `testlock.py add`, as instructed.

## 6. Change ids (jj, workspace t0169)

- `pypluzsx` tests (Tests/ only), `wmskyonm` test count, `yynowpyk` implementation and docs, `puvytmts`
  report, R7, the proposed lock change and task 0226.

## 7. Not verified, open

- W09b/d/e.11 were not rerun at the workspace head. B→C's Mode C text is unchanged, which I checked by comparing
  the fallback reports and by the unchanged rule code path. A component that is reported only gains a report row.
- The guard in `sil_parity.py` is checked on charts (both SILs) and on the made-up fixture. It is not checked
  against SIL shapes it has not seen. Any other shape refuses the kind, so the check fails loudly.
- The blind spot of §1.1: `sil_parity.py` does not compare the module of an extension member (`(extension):`).
  It is a candidate for a separate lock change.
- DECISIONS.md: the orchestrator writes the ruling (KEYPATH-AS-FUNCTION, the report, task 0226).
