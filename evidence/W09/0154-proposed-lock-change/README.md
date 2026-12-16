# Proposed lock change for task 0154 (second version): two lines of the W08.1 goldens

**Status: proposed, not applied.** It replaces the first proposal (rejected in
`evidence/W09/0154-review.md`). Nothing under `Tests/` is changed in any commit, and the real
`.mode-a` is untouched.

## Files

| File | What it is |
|---|---|
| `fixtures.patch` | the lock change; `git apply evidence/W09/0154-proposed-lock-change/fixtures.patch` from the tree root (checked with `git apply --check`) |
| `mode-a-cli-Commands.swift.patch` | the edit of the original; `cd .mode-a && git apply <path>/mode-a-cli-Commands.swift.patch` (checked with `git apply --check` on a copy of `.mode-a/cli`) |
| `W08.1-whole-run.log` | `scripts/checks/W08.1.sh` run as a whole in a scratch copy of the tree with `fixtures.patch` applied and `GIKH_MODE_A_DIR` = a scratch copy of `.mode-a` with the edit: PASS for all five apps |

## The locked files that change (two lines in all)

1. `Tests/Fixtures/W08/apps/cli/sources.sha256`: the `Sources/Commands.swift` line only
   (`22c2fec3…` → `63be8103…`), from the edit below.
2. `Tests/Fixtures/W08/apps/viewer/sources.sha256`: the `Harness/main.swift` line only
   (`8644d3e9…` → `3955a990…`). This is task 0150's rewording of `.mode-a/viewer/Harness/main.swift`,
   which shipped without its W08.1 golden (review, finding 2). It is a comment edit. Run with W08.1's
   own steps and the pinned inputs, the viewer's `scan.table.txt`, `scan.yaml` and `scan.diff` are
   byte-identical to the goldens. Only the hash line differs.

Nothing else changes. The cli's `scan.table.txt`, `scan.yaml` and `scan.diff` stay byte-identical,
and `anchors.txt` holds, `Swift.CaseIterable allCases` included: the edit keeps every symbol the
line used. The whole W08.1 run confirms this ("gikh scan matched the pinned table, yaml and diff
goldens of all 5 example apps (15 outputs); anchors, yaml-as-selection and to-hybrid smoke hold").

## The edit (Commands.swift line 118, line count unchanged)

```swift
    @Argument(help: "אין װעלכן סטיל צו שרײַבן די בוכשטאַבן פֿונעם טעקסט.\nאַלע מעגלעכע סטילן: \(CaseStyle.allCases.map(\.rawValue).joined(separator: ", "))")
```

The ruled `discussion:` form was tried first. It builds in English, but the Yiddish build fails:
`cannot find '״אַרגומענט־הילף' in scope`. `ArgumentHelp` and its `init(_:discussion:…)` are not
in `bibliotek/selection.yaml`, so the generated library has no Yiddish name for them, and this lane
may not touch `bibliotek/`. The orchestrator was told, and this form was used instead. It keeps
the value list, with no new symbol and no period after the last value.

Help in both builds (non-tty, width 80):

```
  <style>                 אין װעלכן סטיל צו שרײַבן די בוכשטאַבן פֿונעם טעקסט.
                          אַלע מעגלעכע סטילן: upper, lower, title, sentence
                          (values: upper, lower, title, sentence)
  <סטיל>                  אין װעלכן סטיל צו שרײַבן די בוכשטאַבן פֿונעם טעקסט.
                          אַלע מעגלעכע סטילן: אױבערשט, נידעריקער, טיטל, זאַץ
                          (values: אױבערשט, נידעריקער, טיטל, זאַץ)
```

Why the wrap is now the same in both builds: ArgumentParser's `String.wrapped(to: 80, wrappingIndent: 26)`
takes 54 characters at a time and breaks at the last newline in them, or else at the last space.

- **Line 1** ends at the explicit `\n`, after 48 characters of prose that holds no name.
- **Line 2** is `אַלע מעגלעכע סטילן: ` (19 characters) plus the list (29 characters in both builds), 48 in all.
  `(values:` would need 9 more characters, so it always starts line 3.
- **Margin:** this holds while the Yiddish list stays between 26 and 34 characters. A rename that
  moves it by more than 3 shorter or 5 longer would bring the problem back.
  - That margin is smaller than the `discussion:` form's (about 30 characters).
  - Unlike the first proposal, it keeps the three showcase symbols and the E8 anchor.
- **Every other help line** of both transcripts was measured: plain prose in the fixed column, and
  no label near the 24-character threshold in only one build (first report, §4).

## To apply (after review)

1. `cd .mode-a && git apply <tree>/evidence/W09/0154-proposed-lock-change/mode-a-cli-Commands.swift.patch`
   (the lane's backup of the untouched `.mode-a/cli` is in its scratch `backup-mode-a-cli/`).
2. `git apply evidence/W09/0154-proposed-lock-change/fixtures.patch`, relock
   (`scripts/testlock.py`), and record the reason in a D-entry.
3. Land the HOLD change of lane t0154 (Examples/cli: Commands.gikh, mode-a.sha256, both expected
   transcripts; evidence/W09/cli). It was made from exactly this edit and must not land without
   steps 1 and 2. With the real `.mode-a`, W09a.2 and W09a.3 fail.
4. Run W08.1, W09a.1–.10, .12 and W09e.1–.7, .10, .12. All passed in the scratch run (report §7).
