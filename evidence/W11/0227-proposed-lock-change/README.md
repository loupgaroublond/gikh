# Task 0227: the proposed lock change

One patch, `lock-change.patch` (`git apply --check` passes at the implementation's head). It changes two locked
scripts; no golden, no known-differences list, no fallback count file and no test moves. Nothing in it is committed
as a change of a locked file: the implementer could not even apply it in the workspace (the permission system
refused editing a locked file, which is right), so every run "with the patch" below ran a **copy** of the patched
scripts from a scratch directory against the workspace (`GIKH_ROOT=<workspace>`), with the locked files untouched.
Runs: `evidence/W11/0227/expansion.log`, `evidence/W11/0227/parity-with-patch.log`.

After applying it the orchestrator relocks `Tests/tests.lock` (and locks `T0227_3_ImplementationChoices.swift` with
`scripts/test-counts/T0227-impl`, which are new files, not changes).

## 1. `scripts/w11/t0227-expansion.sh` (the tests lane's script for this task)

| Old | New |
|---|---|
| `[ -d "$BIN/Modules" ] \|\| fail "no $BIN/Modules: …"`; `-I "$BIN/Modules"` | `MODULES="$BIN/Modules"`; if that is no directory, `MODULES="$BIN"`; fail unless `$MODULES/$LIBRARY.swiftmodule` exists; `-I "$MODULES"` |

**Why.** The library mode could never pass on this machine, whatever the library holds: `swift build
--show-bin-path` is `.build/out/Products/Debug` (the swiftbuild build system), where the modules sit in the products
directory itself and there is no `Modules/`. The script stopped with "no …/Modules: the library module was not
built" right after its own `swift build --product ביבליאָטעק` had built it. The tests lane could not see it: it ran
only the control mode (its report says "the library mode itself and the `query-sort` pair were not run").
`scripts/checks/W07.2.sh` already reads the module directory this way (`Modules` if it exists, else the products
directory). The new line also checks that the library's own module is there, which is what the old message claimed.

**Not a hidden regression:** nothing the script compares changes; the six pairs are compiled and normalised exactly
as before. With the patch: `state` 67, `observable` 128, `model` 138, `query` 112, `query-sort` 112, `predicate`
157 normalised lines equal, exit 0. The control mode (unchanged code path) passes as locked, unpatched.

## 2. `scripts/examples/sil_parity.py` (W09x.11 and W09x.12's helper)

| Old | New |
|---|---|
| a witness in a macro expansion buffer is named `macro(<demangled buffer name>)`: `macro(member macro @״מאָדעל expansion #1 of Author in App)` in Mode C, `macro(member macro @Model expansion #1 of Author in App)` in Mode A | the alignment of the two sources also records, for every word written after `@` or `#` at the same place in both modes whose texts differ, Mode C's word → Mode A's word (`macro_names`); in the buffer name, `macro @<name> expansion` / `macro #<name> expansion` is written with Mode A's name |

**Why.** W09d.12 (swiftdata) fails at the implementation with 15 differences, all of one shape: the five
`PersistentModel` requirements of `Author`, `Book` and `Tag` are witnessed in both modes by the same declaration
(`App.Author.__allocating_init(backingData:)`, `persistentBackingData` get/set/modify, `schemaMetadata`) on the same
line of the same macro expansion; only the expansion buffer's name holds the macro's name, `@Model` against
`@״מאָדעל`. That is exactly the case the task names (risk 1 of docs/w11-plan.md §4, the acceptance line on W09x.11):
"the fix is a normalisation rule with its own tests-first lock change, never a known-differences entry" (W09x.12 has
no list anyway). The other four apps' W09x.12 and all five W09x.11 pass unpatched; the macro buffers of `@State`,
`@Observable`, `@Query` and `#Predicate` hold no requirement witness in these apps.

**Why it hides nothing.** The rule renames only the macro name inside a macro buffer's name, and only to the name
written at the same place of the same line in Mode A. The witness's declaration, its line in the buffer and its
normalised name are still compared. The pairs are kept apart from the classes of the app's own names (review M3):
no framework name joins a class, so no difference between two English names can disappear. A Mode C that expanded
a different macro at that place would still differ in what the buffer declares.

**With the patch** (copies of `scripts/examples/`): W09x.12 passes for all five apps (swiftdata: "Mode C witnesses
every requirement as Mode A does", 135 entries compared); W09x.11 passes for all five with the same reviewed lists
(cli 14, swiftui 3, charts 4, swiftdata 1, viewer 8 listed lines, unchanged); W09.14's self-test (which runs
`sil_parity.py`) passes.

**Tests first.** The task asks for this rule to come with its own tests-first lock change. The implementer did not
write those tests (it may not write the tests of its own fix). What they should pin: a tiny app whose Mode A has
`@M` and Mode C `@<Yiddish M>` on the same line, with a requirement witnessed inside the expansion → the witness
comparison passes; the same with the Mode C macro at another place or line → it still fails; the pair does not
appear in the name classes the report prints.

## What did not move

- W07.1, W07.9, W07.10, W07.11, W08.1, W08.4, W09.0, W09.13, W09.14 pass as locked, with the regenerated library:
  no golden of generated output changed (the manifest is byte for byte the same; the scan goldens of W08.1 do not
  depend on whether a macro entry is a fallback).
- No known-differences list changed; W09x.11 passes for all five apps as locked.
- The fallback counts are in `PROGRESS.md` (not locked) and are updated in an ordinary commit.
