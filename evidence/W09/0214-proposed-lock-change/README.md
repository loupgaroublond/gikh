# Task 0214: proposed lock changes (for review, not applied)

The implementer of task 0214 may not edit `Tests/` or `scripts/`. Each patch below is against the tree at the
implementation's last commit (`git apply --check` passes for each, from the repository root). Each one is
needed only because of what D-0179 item 6 itself causes; no check is loosened beyond that.

## 1. `T0214_1-property-names.patch` (Tests/GikhCoreTests/T0214_1_ModelNamesInModeC.swift)

**Defect in the locked helper.** `propertyNames` reads a line's stored-property name as the text after
`var ` up to `:`. On a forwarder line (`var title: String; var טיטל: String { get … }`, the shape the
same suite pins elsewhere) the helper takes the last `var ` and returns the Yiddish forwarder's name, and on
the shape the suite itself pins it returns `[]`. Two tests fail on that:
`differentYiddishNamesGiveDifferentAsciiNames` and `theSwiftDataExampleHasNoYiddishModelNameLeftInModeC`
(the latter also picks up an enum's computed property line).

**Change:** the helper stops at `;`; the example test keeps only the lines with `"; var "` (the forwarder
lines) before reading names.

**Verified:** the patched helper compiled alone and run on the real Mode C returns
`["name","y_n_a_m_e_nf","y_a_mk_b","y_a_b","name"]` (look-alikes) and
`["name","name","title","summary","birthYear","pageCount","rating"]` (the example); both tests' expectations hold.

## 2. `T0227_2-model-names.patch` (Tests/GikhCoreTests/T0227_2_* and its fixture)

Three locked tests of task 0227 pin Mode C of a model fixture with the Yiddish class and property names,
which D-0179 item 6 replaces. The patch updates the expected text to the forwarder shape
(`final class Y_gs_b { … var name: ״שטריקל; var נאָמען: … }; typealias ״ב = Y_gs_b`), regenerates
`all-five.expected` with `gikh to-hybrid --no-target-facts`, and leaves `model-name` rows out of the
reports those tests compare (they test task 0227's classes).

## 3. `fallbacks-model-name.patch` (scripts/examples/fallbacks.py, W09x.10)

W09d.10 fails on the unknown class `model-name` and on task 0214 not being of kind `fallback`, once per row.
(Its first run also found 4 hidden English tokens, model types inside forwarders; that was a defect of the
code, fixed in change `rwxoqnto`, and the run below has none.) **Change:** `model-name` joins `CLASSES`; a class in the new `FORCED` set (only `model-name`)
needs its task to exist but not to be of kind `fallback`, because these names are a spelling Core Data forces,
not words waiting for a translation (as D-0022's module names). The PROGRESS.md W09-fallbacks table then needs
a `model-name` column (PROGRESS.md is not locked, but the column only makes sense with the script's patch, so it is
proposed alongside: `progress-fallbacks-table.patch`, swiftdata `140/16`, every other app `0/0`).

**Verified:** the patched script on the swiftdata report and Mode C of today with that table:
`swiftdata: every fallback is reported with its class and task, nothing is hidden, and PROGRESS.md records
requirement 10/2, variadic 3/3, macro 10/6, macro-argument 15/7, key-path 8/3, model-name 140/16`.

Open for the reviewer: W11's scripts read `CLASSES` from this file, so W11.2's baseline and tables gain the
class too (the baseline has no `model-name` rows, i.e. 0).

## 4. `known-differences-forwarder.patch` (scripts/examples/known_differences.py, known-differences/swiftdata.txt)

W09d.11 fails with 14 unlisted lines, every one a persisted property's line in `Models`, and on each the only
difference is `Mode C only: App.<Model>.<ascii>.getter` and `.setter`: the forwarder declared on that line
calls the stored property. No line differs in Mode A only, no use elsewhere differs (the forwarder is inlined).

**Change:** a new listable kind `FORWARDER` and 14 entries in `swiftdata.txt`, one per line, each naming
exactly its getter and setter.

**Verified:** `known_differences.py check` (patched) on today's `resolution-parity.txt`:
`known differences: 15 differing lines, 15 listed (references by kind: FORWARDER 28, OPTIONAL 1), 0 unlisted,
0 changed; 0 stale entries`.
