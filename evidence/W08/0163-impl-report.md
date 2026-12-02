# Tasks 0163 and 0164: implementation report

Implementer's report (lane impl-0163). Workspace at commit `97be1d63`; the changes are in the working
copy, nothing committed.

## 1. What changed

| File | Functions | Why |
|---|---|---|
| `Sources/GikhCore/ModeCFallbackContexts.swift` | `FallbackContextRules`: new constant `refusedImplicitInitializer`. `Visitor`: `visit(ExtensionDeclSyntax)` (one call added), `variadicInitializer` (rewritten on the helpers); new `ownVariadicInitializers`, `extendedLibraryType`, `libraryType` (three overloads), `enclosingLibraryType`, `initializerOfLibraryType`, `variadicInitializerLabels`, `variadicInitializerReference`, `visit(MemberAccessExprSyntax)`, `entriesWithOwnInitializer`, `implicitInitializer` | task 0163 |
| `Sources/GikhCore/SyntacticScanner.swift` | `DeclaredNames`: `addType`, `visit(VariableDeclSyntax)`, `visit(TypeAliasDeclSyntax)`; new `addNestedType`, `identifiers` | task 0164 (as the prototype) |
| `docs/b-to-c.md` §4.7 | the `variadic` rule: four new items (other ways to name the initializer, the own initializer, the implicit `.init`, the limits) | |
| `docs/tooling.md` §3.4 | "The program's own members of a framework type" | |

Nothing else in `Sources/` is changed. No change of the target facts or their format, of any public
API, of any locked file.

### Task 0163, the decided rule (D-0126)

`ownVariadicInitializers`: an initializer declared in `extension ״ט { … }` (also inside `#if`; not
`required`), `״ט` the name of exactly one library type that the program does not declare itself, that
writes at least one label and all of whose labels are labels of one variadic entry of that type's
initializer, gets the English labels: replaced when the parameter has a second name, inserted before
the name when it has one; class `variadic`. Local to the file; the same with `--no-target-facts`.

Departures from the prototype:

1. The guard `!declared.contains(name)` (rule B has it at the call: a type name the program declares
   is the program's). The prototype rewrote the declaration even then.
2. `extension ״מ.״ט { init… }` (module-qualified) is covered. At the head and with the prototype it is
   silent (probe p4: English `1 own done`, Mode C `1 done`).
3. The call forms below.

### What the decided rule alone breaks, and the extension of the rule

The decided rule (and the prototype) makes programs silently wrong that are RIGHT at the head: every
call form rule B does not rewrite keeps its Yiddish labels, the own initializer no longer has them, and
the call reaches the framework's through the wrapper. Confirmed with runnable programs on my tool in
the prototype's state: `T.init(l:)`, the reference `T.init(l:)`, `Self(l:)` and `self.init(l:)` in an
extension of T, and the implicit `.init(l:)` printed `1 done` (or `1 2 done`) where the English and
the head's Mode C print `own`. Reported to the orchestrator, who approved extending the rule and
required that the implicit `.init` never become silently wrong.

- **Forms that name the type** (`initializerOfLibraryType`, `variadicInitializer`,
  `variadicInitializerReference`): rule B now also fires, on its unchanged condition, for `״מ.״ט(l: …)`,
  `״ט.init(l: …)`, `״מ.״ט.init(l: …)`, the reference `״ט.init(l1:l2:)`, and, directly in an extension of
  the type, `Self(l: …)`, `Self.init(l: …)`, `self.init(l: …)`. (`״ט(l1:)` as a reference is not Swift.)
  No locked test or golden pins any of these forms as Yiddish: the suite and the checks are as before.
- **The implicit `.init(l: …)`** (`implicitInitializer`, `entriesWithOwnInitializer`): refused when the
  program declares an initializer that writes a label and all of whose labels are labels of a variadic
  initializer entry, and the call's labels are all labels of that same entry. "The program" is the file
  and, with the facts, every file of the target: the existing `TargetFacts.ownMembers` already carries
  every own initializer's Yiddish signature (kind `initializer`), so the cross-file case needed NO
  change of the facts or their format (nothing was added to them). The test is by labels, not by type
  (the facts do not say where an initializer stands): an own type's initializer with such labels
  refuses too (a false refusal).
- **How it is refused is NOT what the orchestrator preferred.** A B→C error with file and line would be
  a new case of the public `BToCError`. The locked `Tests/GikhCoreTests/W04Support.swift:295`
  (`func fp(_ e: BToCError)`) switches over the enum exhaustively, so a new case does not compile
  without a lock change (tried: `error: switch must be exhaustive`). Instead the call's first label is
  written as `gikh_writeTheTypeNameBeforeInit_task0163` (class `variadic`, one source-map entry, C→B
  restores it). No initializer has that label, so the compiler rejects the call at its `.gikh` line:
  `main.gikh:5:65: error: incorrect argument label in call (have 'gikh_writeTheTypeNameBeforeInit_task0163:', expected 'isStoredInMemoryOnly:')`.
  `gikh to-hybrid` itself exits 0; the row is in the fallback report. The proper error
  (`BToCError.implicitInitializer(position:)`, thrown from `ModeCWriter.write`, worded in
  `Sources/gikh/BuildCommands.swift` and `Sources/GikhCore/Verify.swift`) was written and taken out
  again; it is about 30 lines and needs one more `case` in the locked `fp`. For the orchestrator.

### Known regression against the head (for task 0167)

An implicit `.init(l: …)` in a file OTHER than the one that declares the own initializer, converted
WITHOUT target facts (`--no-target-facts`, or one file alone): English prints `1 own done`, the head's
Mode C `1 own done`, Mode C with the change `1 done`, no diagnostic. Probe:
`evidence/W08/0163-impl-probes/p7`, the last block of `results.log`. With the facts (the default for a
directory) the same program is refused. Not fixable locally: without the facts the calling file cannot
know of the declaration.

Still silent as at the head (not made worse; task 0167): the extension on an own typealias (n6), an
initializer of another module, a metatype value (`type(of: x).init(l:)`; not probed).

### Task 0164

As the prototype: a struct, enum, class, actor or typealias declared directly in an extension (also
inside `#if`) counts as a static of that extension; a static declared with a tuple pattern counts with
every identifier of the pattern. Hiding stays by name and only for extensions of types that are not
the project's own (`ownStatics` is unchanged).

## 2. Probes (`evidence/W08/0163-impl-probes/`)

Each `pN/a/Sources/Probe/` is a runnable program, `pN/what.txt` names it, `results.log` has for each
what the English prints, what the head's Mode C prints and what Mode C with the change prints;
`probe.sh.txt` and `run-probes.sh.txt` are the runners (the tests author's runner, with the
`to-hybrid` tool as a parameter). Every converted probe passed `gikh verify` (B→C→B byte-exact).

| # | Case | English | head Mode C | Mode C with the change |
|---|---|---|---|---|
| p1 | `T.init(l: …)` | `1 own done` | `1 own done` | `1 own done` |
| p2 | implicit `.init(l: …)`, own initializer in the same file | `1 own done` | `1 own done` | compile error at the call (refused) |
| p3 | `Self(l: …)`, `self.init(l: …)` in an extension of T | `1 own 2 own done` | the same | the same |
| p4 | own initializer in `extension SwiftData.ModelConfiguration` | `1 own done` | `1 done` (silent) | `1 own done` |
| p5 | the reference `T.init(l:)` | `1 own 2 own done` | the same | the same |
| p6 | `M.T(l: …)`, `M.T.init(l: …)`, `Self.init(l: …)` | `1 own 2 own 3 4 own done` | the same | the same |
| p7 | implicit `.init(l: …)`, own initializer in another file | `1 own done` | `1 own done` | refused; with `--no-target-facts`: `1 done` (**silent: the known regression**) |
| p8 | control: implicit `.init(l: …)`, no own initializer | `1 2 done` | `1 2 done` | `1 2 done` |

The tests author's probes n0 to n11, rerun with the change: every case prints what the English prints
(n2 also with `--no-target-facts`); n6 as at the head (`1 2 own done` against `1 own 2 own done`).

## 3. Tests

`swift build --build-tests -Xswiftc -warnings-as-errors`: Build complete. `swift test`: 1064 tests in
151 suites; **1040 pass, 24 fail**, exactly the known-red ones, in the suites `T0146_1_AnchorRecord`,
`T0146_2_AnchorsLink`, `T0155_1_ImplicitImportsCommand`, `T0151_1_TypeImports`, `T0151_2_Library`; the
25 tests of `T0163_*`, `T0164_*`, `T0165_*` pass. Names: `evidence/W08/0163-impl-tests.log`.
`python3 -I scripts/testlock.py verify`: `lock: 1182 locked file(s) verified`.
`lexicon/canonical.yaml`: SHA-256 `8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e`.

No locked test covers the extended call forms, the refusal, or p4; they rest on the probes. Tests for
them should be written (tests first was not possible: found while implementing).

## 4. Checks (`evidence/W08/0163-impl-checks.log`)

- `--only W07`: 14 passed, 0 failed (W07.1 to W07.11, the lock lines).
- `--only W08`: 7 passed, 0 failed (W08.1 to W08.4, the lock lines).
- `--only W09.0`: 4 passed, 1 failed. `W09.0` PASS. `W09.0b` FAIL: only the known compiler crash of
  task 0151 (run directly: swiftui and charts, `-Onone` and `-O`, `swiftc -emit-sil` exit 139 "While
  deserializing SIL function" of the `CGSize`/`CGPoint` field wrappers; cli, swiftdata and viewer
  compile to SIL in both modes).

No golden differs; no lock change is needed for what is delivered.

## 5. The five apps

`gikh to-hybrid Examples/<app>/Sources -o … --fallback-report …` (facts computed) with the tool at
`97be1d63` and with the change, `diff -r` of Mode C, source maps and reports: identical for all five
(charts 8 files and 35 rows, cli 7 and 30, swiftdata 10 and 67, swiftui 8 and 42, viewer 9 and 21).
The refusal fires in none (the refusal label occurs nowhere). `evidence/W08/0163-impl-apps.txt`.

## 6. Choices no decision settles (for the orchestrator)

1. The refusal is a label the compiler rejects, not a B→C error (§1; the error needs a lock change).
2. The refusal is by labels over all own initializers of the file and the facts, not only those in
   extensions of the library type: a false refusal for an own type's initializer with a variadic
   entry's labels, called as an implicit `.init`.
3. Rule B fires for `M.T(…)`, `T.init(…)`, the reference and the `Self`/`self` forms also where the
   program has no own initializer (the reasoning of `T(…)`: English labels reach every original).
4. `!declared.contains(name)` on the extension; the module of a qualified extension must be the type's
   own manifest module or the umbrella.
5. An initializer marked `required` is skipped (the `members` helper folds it into `overrides`).
6. Task 0164 as the tests chose: a typealias hides like a type; `#if` counts as directly in the extension.

## 7. Not done, and housekeeping

- No new tests (locked suites only). No GUI, no network. No command was refused by the permission
  system. No unexplained failure; nothing under `evidence/spurious/`.
- Files added: `evidence/W08/0163-impl-report.md`, `0163-impl-tests.log`, `0163-impl-checks.log`,
  `0163-impl-apps.txt`, `0163-impl-probes/` (8 programs, 2 runners, `results.log`). Changed: the two
  sources and the two docs of §1.
- Cleanup: the workspace's `.build` and all built probes, tool copies and app conversions in scratch
  are deleted; the workspace is 28 MB, the scratch directory under 1 MB.

VERDICT: DONE
