# Task 0104: implementation (gikh compile links ביבליאָטעק; the three fallback contexts in B→C)

Author: impl-0104 (claude-opus-5-5), 2026-11-30. Workspace `.worktrees/t0104-impl` at head
`02cbc2f` (W08 merged). Implements D-0071. The tests author's prototype
(`evidence/W04/0104-prototype.diff`, scratch `tests-0104/`) was not read; this is written from
the tests, the fixtures, the report §1–§3 and the docs.

## 1. What was done

1. **`gikh compile` and the library (D-0071 items 1–4).** `Sources/gikh/BuildCommands.swift`:
   - new option `--bibliotek <dir>` (once; relative to the working directory);
   - `BibliotekLibrary`: the directory is `--bibliotek` or else the directory of
     `Bundle.main.executableURL` with symlinks resolved. "Found" = `<umbrella>.swiftmodule` and
     `lib<umbrella>.a` both exist there, `<umbrella>` = `ModuleName.compiled(manifest.umbrella)`;
   - found: `_GikhImplicitImports.swift` written into the private temporary directory with the
     text `gikh implicit-imports` writes (now one shared function `implicitImportsText()` in
     `BridgeCommand.swift`), and `<tmp>/_GikhImplicitImports.swift -I <dir> -L <dir> -l<umbrella>`
     passed after `-o` and before the caller's `--` arguments;
   - `--bibliotek` without the library: exit 1 before B→C and before swiftc, one line
     `gikh: --bibliotek <dir>: no built ביבליאָטעק there (no <file>); build it with 'swift build
     --product ביבליאָטעק' in the Gikh package and pass its bin directory ('swift build --show-bin-path')`;
   - not found, no option: compiled as before; only if swiftc fails, one line after the rewritten
     diagnostics: `gikh: note: ביבליאָטעק is not linked: no built library next to gikh in <dir>;
     build it with 'swift build --product ביבליאָטעק' in the Gikh package, or pass --bibliotek <dir>`.
   - Usage line in `main.swift` names `[--bibliotek <dir>]`.
2. **The variadic table (D-0071 item 5).** `ModeCDictionaries.variadics: [DictionaryEntry]`
   (stored, default `[]`, last `init` parameter) in `ModeC.swift`;
   `BibliotekManifest.variadicEntries(converter:)` in `BibliotekManifest.swift`, exactly as the
   held suite's header states; `CompiledBibliotek.variadics` (compiled manifest × compiled lexicon
   through `NameConverter`), passed by `CompiledBibliotek.modeCDictionaries`, which both
   `transpile-for-build` and `compile` use. With today's lexicon it yields one entry,
   `Swift.print(_:separator:terminator:)` ↔ `דרוקן(_:אָפּטײלער:ענדצײכן:)`.
3. **The three fallback contexts (D-0071 item 6).** New `Sources/GikhCore/ModeCFallbackContexts.swift`
   (`FallbackContextRules`), merged in `ModeCWriter.write` after the W04 and dictionary-5 rewrites
   (an earlier rewrite of the same token wins). Rules as in report §3; stated in full in the new
   docs/b-to-c.md §4.7. Each rewritten word is one `fallback` map entry.
4. **Held suite activated.** `cp Tests/Fixtures/T0104/held/T0104_VariadicFallback.swift.txt
   Tests/GikhCoreTests/T0104_VariadicFallback.swift`; `cmp` of the two: exit 0 (§3). No existing
   file under Tests/ or scripts/ changed; `scripts/test-counts/T0104-fallback-contexts` untouched.
5. **Docs.** docs/b-to-c.md: §8 usage line; §8.2 "ביבליאטעק and `--`" replaced by the D-0071 rule
   (where, found, what is added, the two messages, installed gikh, own wrappers through `--`);
   new §4.7 with the three contexts. docs/bibliotek-generator.md §16.1 item 3: "always links …
   always adds it" replaced by "adds it exactly when it links ביבליאטעק … (D-0071, amending
   'always links')".

## 2. Choices beyond D-0071 (for the orchestrator)

1. **Variadic calls and foreign imports (found by locked W04.3).** My first version rewrote the
   W04 fixture `hello-package/main.gikh`'s unqualified `דרוקן(…)` to `print(…)`. That program
   imports its own stand-in wrapper `״פרוב־יסוד`, which declares `דרוקן`; W04.3 then failed ("an
   entry other than the ten keyword/module ones has kind fallback"). Rule added: an
   **unqualified** variadic call is skipped when the file imports a module that is neither a
   manifest module nor the umbrella (compared by Mode B name); such a module may declare N.
   Qualified `״גיך.דרוקן(…)` (a manifest module) matches that module's module-level entries.
   The five apps import only manifest modules, so they are unaffected. Rejected alternative: pass
   the variadic table only when the target links ביבליאָטעק (needs a new plugin→`transpile-for-build`
   flag in both the SwiftPM and Xcode plugin paths; a contract change I did not want to make
   unasked). The locked tests do not pin either; W04.3 is satisfied by both.
2. **Override "own declaration" skip** counts member declarations (any type's or extension's
   member block, also in `#if`) of the same kind and signature without `override`/`required`; locals
   and top-level declarations do not count (they cannot be what a member overrides).
3. **Override choice when the superclass namespace has several candidates** with different English:
   none (the declaration stays Yiddish) rather than falling through to the all-candidates rule.
   If the superclass is a manifest type with no candidate, the all-candidates rule applies (the
   fixture's `״מיין־טעקסט: ״טעקסט־בליק` overriding `צייכן` relies on it).
4. **Override labels:** a label is not rewritten when either side is `_` (the declaration stays
   Yiddish), like a differing label without an internal name.
5. **Variadic table: an item whose words the lexicon lacks gives no entry**, as the held suite
   states; there is no warning for it (print has all three words today).
6. **Lookup source:** `Bundle.main.executableURL` (the kernel's executable path) rather than
   `argv[0]`, so a `gikh` found through `PATH` or a symlink resolves to the real file.
7. The library check runs before B→C (B2 requires that nothing compiles; it also avoids B→C work).

## 3. Verification (all in this workspace, final sources)

- **Warnings-as-errors build:** `swift build --build-tests -Xswiftc -warnings-as-errors` →
  `[124 / 124] GikhCoreTests-product` / `Build complete! (132.14 sec)`.
- **Held suite copy:** `cmp Tests/Fixtures/T0104/held/T0104_VariadicFallback.swift.txt
  Tests/GikhCoreTests/T0104_VariadicFallback.swift; echo cmp=$?` → `cmp=0`.
- **T0104 alone:** `NO_COLOR=1 swift test --skip-build --filter 'T0104_'` →
  `✔ Test run with 22 tests in 3 suites passed after 0.230 seconds.`
- **Full suite:** `NO_COLOR=1 swift test --skip-build` (log
  `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/impl-0104-test2.log`) →
  `✘ Test run with 697 tests in 91 suites failed after 16.498 seconds with 39 issues.`
  The failing tests, all in `W06_11_SmallPoints` (task 0091, not mine), and nothing else:
  ```
  ✘ Test aProjectDictionaryWithAnEmptyNamesLoadsWithNoEntries(_:) with 4 test cases failed … with 4 issues.
  ✘ Test aWarningAfterAWordFmtRespellsIsAtItsPlaceInTheInput() failed … with 7 issues.
  ✘ Test theWritersOwnSkeletonLoadsAndCanBeAppendedTo() failed … with 1 issue.
  ✘ Test aToBWritesPlatformNamesInAvailabilityAsTheyAre() failed … with 8 issues.
  ✘ Test availabilityRoundTripsAndModeCKeepsThePlatformNames() failed … with 5 issues.
  ✘ Test storeWarningsOfAnInputWithNoMarkersAreAtTheirPlaceInTheInput() failed … with 14 issues.
  ```
- **W04 checks minus W04.4b** (run through `check.sh` with `GIKH_CHECKS_DIR` pointing at a scratch
  directory of symlinks to every `scripts/checks/W04.*.sh` except `W04.4b.sh`, so W04.4b never ran:
  `NO_COLOR=1 GIKH_CHECKS_DIR=/Users/yankee/.claude/jobs/7b2fa5e1/tmp/impl-0104/w04checks scripts/check.sh --only W04`):
  ```
  PASS W04.0 … PASS W04.1 … PASS W04.10 … PASS W04.11 … PASS W04.2 … PASS W04.3 …
  PASS W04.4 … PASS W04.5 … PASS W04.6 … PASS W04.7 … PASS W04.8 … PASS W04.9 …
  exit=0
  ```
  W04.11's own line: `gikh compile linked ביבליאָטעק next to the tool, through a symlink and with
  --bibliotek: the program with wrapped names printed expected-output.txt; both hello programs
  built and ran with the library linked and without it; errors stay on .gikh lines; a missing
  library is reported with its remedy` (also run alone with `NO_COLOR=1 GIKH_ROOT=$PWD bash
  scripts/checks/W04.11.sh`: status 0, 2 min 22 s).
  An earlier run of this set failed W04.3 (the finding of §2 item 1, fixed) and W04.6 (only
  because I created this report file while the check ran; it passes on the rerun above).
- **W01.5:** `NO_COLOR=1 GIKH_ROOT=$PWD bash scripts/checks/W01.5.sh` → `gikh compile produced an
  executable that printed exactly expected-output.txt; nothing left beside the source`, exit 0.
- **Lock:** `python3 -I scripts/testlock.py verify --tree-only` →
  `lock: 1 problem(s); first: file is not locked: Tests/GikhCoreTests/T0104_VariadicFallback.swift`
  (expected). No `.build`/`.swiftpm` left under Tests/, scripts/, Spikes/.
- No spurious failures; nothing written to `evidence/spurious/`.

## 4. Close-out facts for tasks 0093–0095 (the five example apps)

Method: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/impl-0104/apps/run.sh`: this workspace's `gikh`
runs `to-yiddish` on `.mode-a/<app>/Sources` (read only), `to-hybrid` on the result, then each
Mode C file is type-checked as the primary file against this workspace's built ביבליאָטעק (the
reviewer's per-file method of `tmp/t0105-impl/apps/tcpf.sh`). Baseline: the 0108 measurement
(`tmp/t0105-impl/apps/table.md`): 15 errors "variadic print", 1 "enum-case-pattern fallback".
Now 118 distinct errors in all (cli 31, swiftui 22, charts 37, swiftdata 16, viewer 12); the
remaining ones are other causes (missing wrappers/words, requirement fallbacks, etc.), none of
the three contexts.

- **0095 (variadic): works on the apps.** All 15 `דרוקן(…)` calls (cli 14, swiftdata 1) are
  written `print(…)`, two with `terminator:` (map entries `print דרוקן` ×15, `terminator ענדצײכן`
  ×2). `cannot find 'דרוקן'` errors: 15 → 0. Remains: bare references and calls in files that
  import a non-ביבליאָטעק module (§2 item 1); only `print` is variadic in today's manifest.
- **0094 (enum-case-pattern): works on the apps.** The one framework case in a pattern,
  viewer `DocumentWindow.gikh:34` `אויב פֿאַל .הצלחה(לאָז פּאַפּקע) = רעזולטאַט`, is written
  `if case .success(let פּאַפּקע)`; its error ("'let' binding pattern cannot appear in an
  expression") is gone (1 → 0). All other app `case` patterns are over the apps' own enums,
  correctly left Yiddish. Remains (untested, not in the apps): `catch` patterns, `.N?`, generic
  qualifiers `T<…>.N`.
- **0093 (override): not exercised by the apps.** None of the five apps' sources has `override`
  or `required init` (grep of `.mode-a/*/Sources`), so there is nothing to measure there; the
  rule is proved only by the unit fixtures (T0104_OverrideFallback, 8 tests). The manifest has 52
  entries with the context. Remains: subscripts, `override class func`, nested classes, `_`↔label.

Whether the tasks can be closed is the orchestrator's call: 0094 and 0095 have no app error
left; 0093 has no app use.

## 5. Doubts

- The foreign-import skip (§2 item 1) is a heuristic: a program that imports its own module and
  also wants Swift's `print` keeps `דרוקן` and gets a compiler error, which it can avoid by writing
  `״גיך.דרוקן(…)`.
- `-I <bin dir>` exposes everything in the bin directory (GikhCore, SwiftSyntax, Yams modules) to
  user programs, as report §5 notes; not narrowed.
- The full test log shows 697 tests and the six W06_11 failures named by the lead; my first
  reading counted five because one is parameterized (4 cases).
- `Bundle.main.executableURL` in a command-line tool relies on Foundation's use of the executable
  path; W04.11 A2 (symlink) and B (lone copy) prove it on this machine.

## 6. Files changed

- `Sources/GikhCore/ModeCFallbackContexts.swift` (new)
- `Sources/GikhCore/ModeCWriter.swift`
- `Sources/GikhCore/ModeC.swift`
- `Sources/GikhCore/BibliotekManifest.swift`
- `Sources/GikhCore/CompiledBibliotekData.swift`
- `Sources/gikh/BuildCommands.swift`
- `Sources/gikh/BridgeCommand.swift`
- `Sources/gikh/main.swift`
- `Tests/GikhCoreTests/T0104_VariadicFallback.swift` (new; byte copy of the held file)
- `docs/b-to-c.md`
- `docs/bibliotek-generator.md`
- `evidence/W04/0104-implementation-report.md` (this file)

## 7. Disk cleanup

After all results were in, I deleted these:
- the workspace `.build` (1.2 GB);
- the workspace `.swiftpm`, which held only empty SwiftPM state;
- the copy of `gikh` in my scratch `apps/`.

No `.build` or `.swiftpm` is left under Tests/, scripts/ or Spikes/. Kept: the app Mode B/C
outputs and logs under scratch `apps/out`, and the check log. `du -sh` afterwards: workspace
`11M`, scratch `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/impl-0104` `1.8M`.

VERDICT: DONE
