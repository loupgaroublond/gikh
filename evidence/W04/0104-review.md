# Task 0104: independent review of the implementation (commit dd2f5a18)

Reviewer: reviewer-0104 (claude-opus-5-5), 2026-11-30. I trusted neither report. All work ran in
scratch `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-0104/`: a `git clone --shared` of the
repository checked out at `6d031a4`, which is dd2f5a18 plus documents only (`git diff --stat dd2f5a1
6d031a4` touches only DECISIONS/tasks/evidence). I checked out a fixed commit because `main` moved to
`fe33a75` (the translator's regeneration) while I was copying. My first rsync copy caught that commit
half-written, so I discarded it. The only file I wrote in the repository is this one.

## Summary

The task's acceptance criteria hold:
- `gikh compile` finds and links the library as D-0071 says.
- The one-file program with wrapped names compiles and runs.
- Both hello programs build with and without the library.
- The three fallback contexts work on the unit fixtures and on the apps.
- Nothing locked was bent.

I found no must-fix. There are four should-fix findings. One of them (F1) is a **silent
change of meaning**. It sits in the per-file approximation that D-0071 itself chose ("names the
file declares itself are skipped"), so it is a gap in the decision, not a slip in the code. It must
be closed before any program is claimed to round-trip, and the fix needs the module-wide view
that W09's per-target prepass brings. F2 shows that D-0078's stated workaround does not work.

## 1. Was anything bent?

- `python3 -I scripts/testlock.py verify` on the clone → `lock: 727 locked file(s) verified`
  (before the build and again at the end).
- `cmp Tests/Fixtures/T0104/held/T0104_VariadicFallback.swift.txt
  Tests/GikhCoreTests/T0104_VariadicFallback.swift` → identical. The activation commits
  `189448a`, `f4d4905` and `9ff5735` add only that file, `scripts/test-counts/T0104-variadic-fallback`
  and two lock lines. dd2f5a18 itself touches nothing under Tests/, scripts/ or Spikes/
  (`git show --stat dd2f5a18`).
- `shasum -a 256 lexicon/canonical.yaml` →
  `8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e`.
- No branch is keyed to a fixture. A grep of `ModeCFallbackContexts.swift`, `BuildCommands.swift`
  and `BibliotekManifest.swift` for fixture words (`פרוב`, `Kit`, `Outcome`, `TextView`, `fixture`,
  `T0104`) finds nothing. The rules are generic over manifest data. The one fixture-motivated
  rule (the foreign-import skip) is stated generally and recorded as D-0078 item 1.

## 2. `gikh compile` and the library

These were all run with the clone's `gikh`, or with copies of it and of the library files in
scratch directories:

| Attack | Result |
|---|---|
| `--bibliotek X --bibliotek X` | exit 64, `gikh: compile takes one --bibliotek` plus usage |
| relative `--bibliotek .build/out/Products/Debug` from the repository root, with a lone copy of gikh | exit 0, output correct |
| a directory with only `ביבליאָטעק.swiftmodule` | exit 1, `… no built ביבליאָטעק there (no libביבליאָטעק.a); build it with 'swift build --product ביבליאָטעק' …`; nothing at `-o` |
| a directory with only `libביבליאָטעק.a` | exit 1, the same line naming `ביבליאָטעק.swiftmodule` |
| the umbrella's two files only, without the wrapper modules | accepted as "found", then a compiler error (F4) |
| an empty `.swiftmodule` directory and an empty `.a` | accepted as "found", then a compiler error (F4) |
| a stale library: the main checkout's `.build` of 2026-11-29, used read-only through `--bibliotek` | links and runs the W04.11 program correctly; nothing detects the age (N3) |
| a program declaring its own `סטרוקטור ״שטריקל` | its own type wins; it compiles and prints `5 x` |
| `אימפּאָרט Foundation` (English) in Mode B | `import Foundation` passes through. `דרוקן(…)` is then not rewritten (foreign-import skip): `error: cannot find 'דרוקן' in scope`. Loud, see §4 |
| gikh reached through a symlink chain (`links dir/ג link` → `l2` → `with space/גיך דיר/gikh`), the source in `src ספּייס/פּראָגראַם.gikh`, `-o "out דיר/פּראָג ram"` | exit 0, output equals `expected-output.txt` |
| the same symlink found through `PATH` under another name (`gikhx`) | exit 0 (`Bundle.main.executableURL` resolves to the real file) |
| a lone gikh with `--bibliotek` naming a directory with spaces and Hebrew | exit 0 |
| a lone gikh with no option, on the W04.11 program and on a program with no `import` | both fail with the compiler's error plus the one `gikh: note: ביבליאָטעק is not linked: …` line |

The implicit import is added exactly when the library is linked. Without the library, hello
builds (W04.11 C2, W01.5, W04.7). With it, `״שטריקל` resolves with no `import` (A1, my
`own.gikh`).

## 3. The three fallback contexts: probes

My inputs are under `probes/` in scratch. Harness `probes/rt.sh`:
- `gikh to-hybrid <dir> -o c`;
- `gikh to-yiddish c/<f>.swift` (C→B with the `.gikhmap`);
- `cmp` with the input;
- list of the map's `fallback` rows.

Mode C was type-checked or compiled with `swiftc … _GikhImplicitImports.swift -I/-L <bin>
-lביבליאָטעק`. **C→B restored every probe byte for byte** (`RT OK` on all 9 files), and every
rewritten token had exactly one `fallback` row. Comments, string text and member calls
`x.דרוקן(…)` were never touched. A call inside an interpolation is rewritten, which is correct.

### F1 (should-fix; silent). A variadic call is rewritten when the program declares `דרוקן` in another file

Reproduction (`probes/v2/b`, three files of one module):

```
Logger.gikh:  סטרוקטור ״לאָגער { פֿונקציע דרוקן(_ זאַכן: ״אַבי...) { העלפֿער(זאַכן.צאָל) } }
helper.gikh:  פֿונקציע העלפֿער(_ נ: ״גאַנץ) { דרוקן("LOG", נ) }
main.gikh:    פֿאַרלענגערונג ״לאָגער { פֿונקציע לויפֿן() { דרוקן("inside", "extension") } }
              לאָז ל = ״לאָגער()
              ל.לויפֿן()
```

B→C writes `print("inside", "extension")` in main.swift (map row `4:9 print <- דרוקן`). The
member keeps its Yiddish name in Mode C, so the call no longer reaches it. It compiles with no
diagnostic and prints `inside extension`; the call means `self.דרוקן`, which prints `LOG 2`.
The same happens for a top-level `פֿונקציע דרוקן(…)` in one file called from another.

The rule's "declared" set is the current file's declarations only. A Yiddish author naming a
logger's or printer's method `דרוקן` ("print") is ordinary.

A→B produces it too. An English `extension Logger { func run() { print(…) } }` with
`Logger.print` declared in another file becomes `דרוקן(…)`, and B→C turns it into
`Swift.print`. So the A→B→C round trip changes meaning.

The five apps declare no `print` (`grep -rnE 'func print\b|var print\b|let print\b'
.mode-a/*/Sources`: none), so they are unaffected today.

**Fix:** the variadic rule needs the target's declared names, the per-target prepass of the W09
plan (Q11). Until then, either rewrite unqualified calls only when no file of the target declares
N, or record that per-file B→C can change meaning here.

### F2 (should-fix). D-0078 item 1's workaround (`״גיך.דרוקן(…)`) does not work, and A→B writes calls B→C cannot compile

1. `probes/q/q.gikh` (`אימפּאָרט ״יסוד` / `״גיך.דרוקן("a", "b", אָפּטײלער: "-")`) → B→C
   `״גיך.print("a", "b", separator: "-")` → `gikh compile`:
   `q.gikh:2:3: error: cannot find '״גיך' in scope`.
   - Cause: B→C rewrites a module qualifier (§3.3 rule 2) only when the same file imports that
     module, and `״גיך` is never imported explicitly, only through `_GikhImplicitImports.swift`.
   - With an explicit `אימפּאָרט ״גיך` (`q2.gikh`) it gives `_גיך.print(…)`, compiles and prints
     `a-b`.
   - I verified that `_גיך.print("…")` also compiles with **only** the implicit-imports file
     (`probes/q/main.swift`). So B→C could treat the Swift group as imported whenever the implicit
     file is in play.
2. The qualified branch is skipped when the file declares `דרוקן` anywhere (`declared` is
   checked before the module test, as docs/b-to-c.md §4.7 says). That file is exactly where
   qualifying is needed: an own `דרוקן` calling Swift's. This contradicts D-0078's "a qualified
   call always matches".
3. A→B writes English `Swift.print(…)` as `״גיך.דרוקן(…)` without an import
   (`probes/v1/b/Logger.gikh`). The type check gives `Logger.gikh:4:9: error: cannot find '״גיך'
   in scope`, for two reasons: the qualifier is not rewritten, and the file declares `דרוקן`. This
   part is older than 0104 (qualification by an implicitly imported module), but 0104's workaround
   rests on it.

**Fix:**
- rewrite the `״גיך` qualifier when the library is linked, or have A→B write the import;
- check `declared` only for unqualified calls;
- correct D-0078 item 1 and §4.7.

### F3 (should-fix; loud). The "own declaration" skips of `enum-case-pattern` and `override` see one file, and enum patterns ignore own static members

These are compile errors, not meaning changes:

- **Own enum in another file** (`probes/e1`): `Models.gikh` declares `ענומעראַציע ״פֿאַזע { פֿאַל
  אַרויף; פֿאַל אַראָפּ; פֿאַל הצלחה(״גאַנץ) }`; `main.gikh` switches over it. B→C writes `case .up`,
  `.down`, `.success(let n) where …` → `error: type '״פֿאַזע' has no member 'up'` (four errors).
  The framework patterns in the same file are correct and compile:
  - `if case .success(let v) = r, v > 2`;
  - nested `.some(.some(let w))`;
  - `״שוועבנדיק־פּונקט־אָפּקײַלעכונג־כּלל.down`.
- **Own static members, same file** (`probes/e3`): `struct ״ריכטונג: ״גלײַכבאַר { static let
  אַרויף …; static let אַראָפּ … }` with `switch d { case .אַרויף: … }` → `case .up` → `error: type
  '״ריכטונג' has no member 'up'`. The skip counts only enum case declarations, so this fails even
  within one file.
- **Own class hierarchy across files** (`probes/o2`): `Base.gikh` has `func קאָדירן(_:)` and `var
  אַרגומענטן`, and `main.gikh` has `class Sub: ״באַזיס { override … }`. B→C writes `override func
  encode` / `override var arguments` (the all-candidates rule; JSONEncoder.encode,
  ProcessInfo.arguments) → `error: method does not override any method from its superclass`.
  - The override table holds common names: `default`, `main`, `shared`, `arguments`,
    `environment`, `locale`, `string(from:)`, `encode(_:)`, `decode(_:from:)`.
  - Own class hierarchies split over files are ordinary.
- **Coarse but documented:** a file that declares an own case `עפּעס` (`probes/e2`, `enum Local
  { case some(Int) }`) leaves every `.עפּעס` in the file Yiddish, including those over
  `[Int?]`. The same holds for `override` against any same-signature member of any type in the
  file.

The apps are not affected:
- viewer's own cases (`.טעקסט`, `.מפּלה`, `.לײדיק`, `.שליסלוואָרט` …) are not manifest case
  names, and stay Yiddish (checked);
- no app has `override` (implementer's grep, not repeated).

**Fix:** the same module-wide declared-name set as F1. For enum patterns, also count own
`static` members.

### F4 (should-fix, small). "Found" checks two files; an incomplete library leaks the temporary file name

`--bibliotek` naming a directory with only `ביבליאָטעק.swiftmodule` and `libביבליאָטעק.a` (no
wrapper modules) is accepted. The program with no import (`noimp.gikh`) then fails with:

```
/var/folders/…/T/gikh-compile-…/_GikhImplicitImports.swift:2:19: error: no such module '_גיך'
```

There is no `gikh:` line. This contradicts docs/b-to-c.md §8.2 ("the file is never named in
diagnostics"). An installer that copies only the umbrella's two files, which D-0071's "an installed
gikh needs the library files beside it" invites, would hit it. Empty files are accepted the same
way.

**Fix:** also require the Swift group's compiled module (`_גיך.swiftmodule`), or add a note
when a linked compile fails with "no such module".

### Notes

- **N1. The file-wide variadic skip.** Any declaration named `דרוקן` (a parameter, a local)
  leaves every call in that file Yiddish. In `probes/v1/b/main.gikh` a parameter `_ דרוקן` in
  one function kept `דרוקן(s, ענדצײכן: …)` elsewhere in the file. The result is loud (cannot
  find), and it is documented.
- **N2.** Patterns not covered, all left Yiddish and so loud, as documented:
  - `catch` patterns;
  - `.N?`;
  - `T<…>.N` (`probes/e2`: `״רעזולטאַט<״גאַנץ, ״טעות>.הצלחה` stays).

  Override checks of subscripts, `class func` and `_`↔label are not covered either.
- **N3.** A stale or foreign-compiler library is not detected. It works when the names agree;
  otherwise compiler errors pass through. This is acceptable, but worth a line in the
  installation task.
- **N4.** `-I <bin dir>` exposes GikhCore, SwiftSyntax and Yams. This is already task 0118.

## 4. D-0078 item 1, the foreign-import heuristic, in both directions

- **Skip when it should rewrite (loud).** Any file importing a module outside the manifest keeps
  every unqualified `דרוקן(…)`, and compiling it fails with `cannot find 'דרוקן' in scope` and no
  hint. Reproductions:
  - `probes/imp/darwin.gikh` (`אימפּאָרט Darwin`);
  - `en-import.gikh` (`אימפּאָרט Foundation`).

  The only working escape is `אימפּאָרט ״גיך` + `״גיך.דרוקן(…)` (`darwin-q.gikh` prints `z`), not the
  qualified call alone (F2).
  - The five apps: every import is a manifest module (`grep -rhoE 'import [A-Za-z_]+'
    .mode-a/*/Sources`: AppKit, ArgumentParser, Charts, Foundation, Observation, SwiftData,
    SwiftUI, UniformTypeIdentifiers), so there is no exposure.
  - Ordinary programs: often exposed. Files of multi-target packages import their own modules,
    and `Darwin`, `os`, `Dispatch` and `Combine` are common.
- **Rewrite when it should skip (silent).**
  - A foreign module declaring `דרוקן` is caught only if the file imports it. Swift imports are
    per file, so that part is sound.
  - The silent hole is the *same* module's other files (F1), which this heuristic does not
    address at all.
- **The rejected alternative (variadics only when the target links the library), now
  task 0118's first proposal, is not safer.**
  - With the library linked and the program's own wrapper imported (W04.11 A3 builds exactly
    that: W04.7's hello with its `_פרוב_יסוד` wrapper and the library), it would rewrite
    `דרוקן(…)` to `print(…)`. The call would silently move from the wrapper's `דרוקן` to
    Swift's, and the check would still pass because the output is the same.
  - It does not touch F1 either.

  My judgement: keep the import heuristic, and add the target-wide declared-name set (W09
  prepass) to close F1. 0118's wording ("replace it by knowing whether the target links the
  library") should be changed.

## 5. The measurement claims (§4 of the implementation report)

I reran the implementer's method (`impl-0104/apps/run.sh`) for **cli and viewer**, with my
clone's `gikh` and library (my copy: `reviewer-0104/apps/run.sh`; the diff against theirs is
only the paths and the app list). Results:

- **cli:** 14 `דרוקן(` in Mode B → 14 `print(` in Mode C; map rows `14 print <- דרוקן`, `2
  terminator <- ענדצײכן`. There is no `cannot find 'דרוקן'` among the errors; 31 distinct
  errors, the same as the report.
- **viewer:** one enum-case row, `success <- הצלחה`; `DocumentWindow.swift:35` reads `if case
  .success(let פּאַפּקע) = רעזולטאַט {`. The own cases in `PaneViews` and `SourceTextView` stay
  Yiddish. 12 distinct errors, the same as the report; none is a `let`-binding or case error.

Not rerun: swiftui, charts, swiftdata, so swiftdata's 15th `print` is unchecked.

## 6. Build, tests, checks

- `swift build --build-tests -Xswiftc -warnings-as-errors` → `Build complete! (109.15 sec)`,
  exit 0.
- `NO_COLOR=1 swift test` → `✘ Test run with 736 tests in 101 suites failed after 5.220 seconds
  with 116 issues`. All 20 failing tests are in allowed families: 15 `W08R_`, at most the 18
  allowed, and 5 `W07_10_`.
  - `W08R_1`: `anInitializerCallIsKeptExactlyWhenItSpellsAnEnglishLabel`,
    `theDecisionsHoldWithAllCallsInOneFile`.
  - `W08R_2`: three tests.
  - `W08R_3`: one.
  - `W08R_4`: six.
  - `W08R_5`: three.
  - `W07_10_Autoclosure`: two.
  - `W07_10_ConstantRange`: two.
  - `W07_10_FormArguments`: one.

  No other test failed. `T0104_OverrideFallback`, `T0104_EnumCasePatternFallback` and
  `T0104_VariadicFallback` passed.
- `NO_COLOR=1 GIKH_ROOT=<clone> bash scripts/checks/<id>.sh`:

  | Check | Exit | Time | Last line |
  |---|---|---|---|
  | W04.11 | 0 | 46 s | `gikh compile linked ביבליאָטעק next to the tool, through a symlink and with --bibliotek: … a missing library is reported with its remedy` |
  | W04.3 | 0 | 107 s | `source map verified: 65 entries, 10 keyword/module entries exact, …` |
  | W04.7 | 0 | 15 s | `gikh compile with relative -o, -I and -L built hello, …` |
  | W01.5 | 0 | 7 s | `gikh compile produced an executable that printed exactly expected-output.txt; …` |

- No spurious failures. Nothing was written to `evidence/spurious/`.

## 7. What I did not check

- W04.4b, the other W04 checks, and any GUI check.
- The Xcode plugin path, and whether `transpile-for-build` gets the same variadic table there.
- The swiftui, charts and swiftdata apps.
- `override` inside `#if` and inside extensions beyond the fixtures.
- Compile time.
- An installed layout: only scratch copies of the bin directory.
- A library built by a different compiler version.

## 8. What I deleted

I deleted the following in scratch:
- the clone with its `.build`, 1.2 GB;
- `cli/`, 103 MB of gikh copies and library copies;
- the apps' type-check copies (`apps/out/*/tc`);
- every probe executable.

I kept:
- the probe sources and Mode B/C outputs;
- the app Mode B/C outputs;
- the logs (`build.log`, `test.log`, `check-*.log`).

`du -sh` of `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-0104` afterwards: 1.4 MB. Nothing
was built in the main checkout.

## 9. For the orchestrator (choices and follow-ups)

- Into task 0118, or a new task:
  - F1 and F3 together (the target-wide declared-name set for the three contexts, plus own
    `static` members for patterns);
  - F2 (the `״גיך` qualifier, `declared` only for unqualified calls, the D-0078 and §4.7 text);
  - F4.
- D-0078 item 1 should drop "a qualified call always matches" and the stated workaround until F2
  is fixed. 0118's first follow-up should not prefer gating on the linked library (§4).
- Tasks 0094 and 0095 have no app error left in cli and viewer. Closing them is reasonable only
  with F1 and F3 open as follow-ups, since the rules are per-file by decision.

VERDICT: ACCEPT WITH FOLLOW-UPS
