# W02 follow-ups: implementation (tasks 0026–0029, 0040)

Workspace: `.worktrees/hardening`. Decision: D-0026 (and D-0025 for 0040). Nothing under `Tests/`
or `scripts/` changed (`python3 -I scripts/testlock.py verify`: "158 locked file(s) verified").
Changed: `Sources/GikhCore/{Orthography,ProjectDictionaryLoader,LexiconLoader,Lexicon,LexiconCheck}.swift`,
`docs/lexicon-format.md`, `docs/mode-b-lexer.md`. No public API removed; one public function added.

Honesty note: I ran `jj diff --stat` once to list the changes; it is read-only for the repo
history but snapshots this workspace's working copy into the operation log.

## Per task

- **0026 (W02_11).** New `Orthography.isForbiddenInName(_:)` = `isForbiddenFormatCharacter` OR
  `isDefaultIgnorableCodePoint` OR `isBidiControl`. `validateName` uses it; same error and offset
  as W02.2. `isForbiddenFormatCharacter` is unchanged (locked W02.2 sweep pins it to the three
  ranges). The project dictionary loader's `yiddish` scan uses the new predicate too, so the
  five project cases give `invalidValue(line, "yiddish", .disallowedCharacter(offset, scalar))`.
- **0027 (W02_12).** The same `yiddish` scan in `ProjectDictionaryLoader` also stops at the first
  Latin letter (`isLatinLetter`): ASCII letters, plus any scalar of a letter category in a Latin
  block (U+00AA, U+00BA, U+00C0–U+02AF, U+1D00–U+1DBF, U+1E00–U+1EFF, Latin Extended C/D/E,
  ligatures U+FB00–U+FB06, fullwidth Latin, a few letterlike Latin letters, U+10780–U+107BF,
  U+1DF00–U+1DFFF). The standard library has no script property, so the block list is mine.
  Offset is over the whole value (labels included); first offender of either kind wins. Digits pass.
- **0028 (W02_13).** In `readCommon` (after `english` is validated), if `english` is word-class
  and `yiddish` contains ״, throw `invalidValue(entry, "yiddish", .disallowedCharacter(<offset of
  first ״>, ״))`. Acronyms and entries without `english` are untouched.
- **0029 (W02_14).** `containsWord`, `entries(yiddish:)`, `officialSpelling(ofVariant:)` compare
  with `HebrewText.sameScalars`. Callers in `Sources/`: none of the three is called by other
  source code. `LexiconCheck.missingWords` documents itself as "where `containsWord` is false" but
  used a `Set<String>` (canonical equivalence); it now keys by scalar arrays, so it agrees. Its
  inputs (project entries, keyword entries) are already in stored form, so no behaviour change on
  real data. Not changed: `VariantRewriter` (dictionary keyed by `String`, documented as `String`
  equality, callers normalize first) and `NameMap`/`NameConverter` lookups; outside the task's
  three lookups, flagged for the lead.
- **Docs.** `docs/lexicon-format.md`: §2.2 (scalar-exact lookups), §2.3 (the wider set, and that
  `isForbiddenFormatCharacter` stays the table), §6.3 (the ״ rule row), §8 (`yiddish` rule:
  whole set plus Latin letters, digits allowed).
- **0040.** `docs/mode-b-lexer.md`, doc only: §3.2 drops U+FE00–U+FE0F and U+E0100–U+E01EF from
  operator continuations and says why (point 2); §4.1 limits the marker rule to code state, adds
  the `#`s / `..` / decimal-number cases (point 4) and a bullet that a marker after the opening
  quote is string text (point 3); §4.3 states the exact-`#` close and `#"a"##` (point 1); §5.4
  states backtick tracking and that neither flip reports character/marker errors (points 5, 6).
  Points 7–9 of D-0025 are not doc corrections and were left. I also updated two sentences
  (§4.1, §11 "0026") that said `validateName` is unchanged, which is no longer true.

## Choices the docs and tests did not settle

1. The ״ rule is in `readCommon`, so it also applies to the **candidates** tier (the design's
   reservation of ״ is not tier-specific). The real lexicon (129 candidates) still loads.
   Not applied to candidates' `alternatives` (they have no `english` of their own).
2. "Latin letter" = the block list above (no script property in Swift's stdlib).
3. `LexiconCheck` switched to scalar keys (consistency with 0029); `VariantRewriter` and `NameMap`
   left on `String` equality.

## Results (foreground, `NO_COLOR=1`)

- `swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, no warnings.
- `swift test`, last lines:
  ```
  ✔ Test everyOtherLetterMarkAndDigitIsAccepted() passed after 0.859 seconds.
  ✔ Suite W02_11_OtherInvisibleCharacters passed after 0.860 seconds.
  ✔ Test run with 238 tests in 21 suites passed after 0.860 seconds.
  ```
- `scripts/checks/W02.9.sh`: "lexicon/ loads cleanly" (100 entries, 129 candidates, no conflicts).
- `scripts/checks/W02.10.sh`: "lexicon: the keyword entries build a table with no collision and no missing word".
- `scripts/checks/W03.7.sh`: "compiled keyword table is current (107 lines)".

## Tests I think are wrong

None.

VERDICT: DONE — 238 tests pass
