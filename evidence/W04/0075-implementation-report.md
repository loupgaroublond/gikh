# Task 0075 implementation report (modifier details in Mode C)

Workspace: `.worktrees/t0075`. Nothing under `Tests/`, `scripts/` or `Spikes/` was edited. No jj/git write was run.

## What changed and why

- `Sources/GikhCore/ModeBRoles.swift` (B→C, +4 lines): in the name pass, an identifier token whose
  `keyPathInParent` is `\DeclModifierDetailSyntax.detail` and whose lexer word has a
  `keywordSpelling` is skipped as a name. It therefore falls into `ParsedModeB.keywords`, and the
  existing first row of BC §3's table makes `ModeCWriter` write its English with kind `keyword`.
  `ModeCWriter.swift` needed no change. A detail that is no row's word has no `keywordSpelling`, so
  it stays a name (`private(אנדערע)`, `name` entry); the same word elsewhere is untouched (the check
  is by syntactic position only).
- `Sources/GikhCore/CToB.swift` (C→B): step 3.2 now also replaces an identifier token that is a
  `DeclModifierDetailSyntax.detail` and whose text is a row's `english` with the row's `yiddish`
  (`isModifierDetail`). By role, not from the map: C→B still reads only `module`/`fallback`
  entries (D-0043 item 1 precedent). Consequence: a Latin detail in Mode B comes back Yiddish,
  so `verify` reports it like any Latin keyword.
- `docs/b-to-c.md`: new §3.4a "The detail of a declaration modifier" right after §3.4 (not
  numbered §3.5, because "BC §3.5" is referenced from `docs/b-to-c.md` §7, the W04 report and
  elsewhere). States the rule, the exception to §3.1, what is unaffected, C→B by role, and the
  diagnostics effect.
- `docs/fmt-and-verify.md` §5.3 step 3.3 extended with the detail rule; §5.4 proof bullet and the
  "not recoverable" table (new row: Latin detail) updated.

## Diagnostics (D-0039)

The new `keyword` entries make `set` / `unsafe` count as keywords the file uses, so quoted English
is rewritten. Real run (`private(set) let` in a real-table program):
`bad.gikh:8:7: error: 'פּריוואַט(שטעלן)' modifier cannot be applied to read-only properties`.
Sensible. (Pre-existing, not from this change: the same run rewrote the bare English word `is` in
"'באלאנס' איז a 'let' constant", because the renamer matches `is` as a keyword run; out of scope.)

## Results (NO_COLOR=1, foreground)

`swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, no warnings.

`swift test -Xswiftc -warnings-as-errors` (exit 0), last lines:
```
✔ Suite W02_13_GershayimInLowercaseWord passed after 2.771 seconds.
✔ Test run with 352 tests in 34 suites passed after 2.772 seconds.
```

Scripts (all exit 0; last line of each):
```
W04.9: 19 W04_9_ tests ran and passed
       (its earlier pass line: "the program with private(set), fileprivate(set) and nonisolated(unsafe) compiled, printed its three lines and verified")
W04.1: 6 goldens type-check against the prelude modules
W04.2: negative control: problems.yaml was refused with exit 1
W04.3: source map verified: 65 entries, 10 keyword/module entries exact, every Mode C token mapped, one directive line, 15 lines
W04.4: the Mode B hello printed exactly expected-output.txt through swift build (no new warnings) and gikh compile; nothing left behind
W04.5: gikh reported the error at .gikh:4:23 with the Yiddish names; xcodebuild reported it at main.gikh:13
W04.6: all five fixture builds behaved as required and left every file outside .build/ unchanged
W04.7: gikh compile with relative -o, -I and -L built hello, which printed exactly expected-output.txt; gikh compile added only out/hello to the working directory and TMPDIR is empty
W04.8: 12 W04_7_ tests ran and passed
W05.1: 81 files: the second run changed none; the first run changed all 20 fmt inputs
W05.2: gikh fmt - reproduced the .expected bytes of 19 fixtures (letters replaced by U+05D0 on both sides)
W05.3: all four W04 build fixtures round-trip byte for byte through the real tool
W05.4: gikh verify named all four problems, a real non-official spelling, passed on fmt output and rejected both usage errors with 64
W05.5: prepared text: 12 U+05F4 and 12 U+0022 in order, output is the input plus markers only
W05.6: the unformatted file was rejected by swift build, transpile-for-build and compile with the fmt message; the repository is unchanged
W05.8: compiled spelling table is current (946 lines)
W01.4: plugin-hello built from one .gikh, printed exactly expected-output.txt, and left the tree unchanged
W01.5: gikh compile produced an executable that printed exactly expected-output.txt; nothing left beside the source
W01.7: both builds failed and named the .gikh file and line of the deliberate error
```
Note: W01.4/W01.5/W01.7 exit 1 with "GIKH_ROOT is not set" unless `GIKH_ROOT` is exported (they
use `${GIKH_ROOT:?}`); run with `GIKH_ROOT=$PWD`. Not a defect of this task.

Cleanup: removed `Spikes/plugin-error/.build`, `Spikes/plugin-hello/.build`,
`Spikes/xcode-error/.build` left by the W01 checks; `find Tests Spikes scripts \( -name .build -o -name .swiftpm \) -type d`
prints nothing. `python3 -I scripts/testlock.py verify --tree-only` reports exactly 7 problems, all
"file is not locked" for the new files: `Tests/Fixtures/W04/modifier-details/corpus/{details.expected,details.gikh}`,
`Tests/Fixtures/W04/modifier-details/lexicon/{candidates,canonical,suggested}.yaml`,
`Tests/GikhCoreTests/W04_9_ModifierDetails.swift`, `scripts/checks/W04.9.sh`.

## Unchanged test files

```
c2d2d570c5846f35301b4db5ef6e04db6f7aea123d6152ac162f4b28366725b3  scripts/checks/W04.9.sh
506035cef8ea0dc04172402eadef4d78e9454741d3991643f72d62eefb27060b  Tests/GikhCoreTests/W04_9_ModifierDetails.swift
```

## Real-code trial

A Mode B program written by a Python script (explicit code points, words from the real
`CompiledKeywordTable`), then `gikh fmt` (changed the file: markers added), using
`private(set)`, `fileprivate(set)`, `unowned(unsafe)` and `nonisolated(unsafe)` with the W04
wrapper module (scratch: `$CLAUDE_JOB_DIR/tmp/t0075-real/`). Mode B without markers:
```
סטרוקטור ״קונטע {
    פּריוואַט(שטעלן) באַשטימען באלאנס = 0
    טעקעפּריוואַט(שטעלן) באַשטימען קאנטא = 1
    ...
ענדגילטיק קלאַס ״האלטער {
    הפֿקר(אומזיכער) לאָז בעל: ״נאמן
    ...
אומאיזאָלירט(אומזיכער) באַשטימען גלובאל = 40
```
Mode C (transpile-for-build): `private(set) var באלאנס = 0`, `fileprivate(set) var קאנטא = 1`,
`unowned(unsafe) let בעל: ״נאמן`, `nonisolated(unsafe) var גלובאל = 40`.
`gikh compile` exit 0; the program printed `10`, `1`, `7`, `42` (expected); `gikh verify`:
"verified 1 files: no problems", exit 0. No ASCII `(set)`/`(unsafe)` in the Mode B file.
(First attempt used a parameter typed `״צאל`; fmt normalized it to the official `״צאָל`, which the
W04 wrapper does not declare. Unrelated to this task; the trial avoids the type annotation.)

## Choices the task did not settle (for DECISIONS.md)

1. The rule is in `ModeBRoles` (the detail is removed from `ParsedModeB.names` and becomes a
   `KeywordUse`), not a special case in `ModeCWriter`. Effect beyond B→C: anything reading
   `ParsedModeB.names` (name audits, the diagnostic renamer's name set) no longer sees such a
   detail as a name. This matches "it is a keyword use", and keeps the `ParsedModeB` invariant
   (names-with-spelling + keywords = all converted tokens).
2. Any keyword row's word is accepted as a detail, not only the Swift-valid ones (`set`, `safe`,
   `unsafe`, `nonsending`): `פּריוואַט(<get>)` becomes `private(get)` and the compiler reports it
   in English terms. C→B is symmetric (any row's `english`). Simpler, and the compiler is the
   judge of validity.
3. Section numbering: the B→C rule is §3.4a, to keep existing "BC §3.5" references valid.

## Tests or scripts I think are wrong

None. W04.9.sh ran end to end; every step after its former failure point (run, compare three
lines, verify, ASCII-detail guard, W04_9_ suite with count ≥ 19) behaved as written.

VERDICT: DONE — 352 tests pass
