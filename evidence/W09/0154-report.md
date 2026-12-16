# Task 0154 lane report: W09a.8 and W09a.9

Workspace `.worktrees/t0154` (jj), base `f302c685`. Scratch: the job's `tmp/t0154/`.

## 1. The failures before any change

`NO_COLOR=1 GIKH_MODE_A_DIR=.mode-a scripts/check.sh --only W09a.8` (and `.9`), at `f302c685`:

- **W09a.8 FAIL**: "the transcript of the Yiddish build differs from Examples/cli/expected-transcript.txt".
- **W09a.9 FAIL**: "the transcript differs from Examples/cli/expected-transcript.txt (W09a.8 says where)".

The full diff (expected against the Yiddish build's run) had three kinds of difference, none of
them task 0154's wrap yet (the byte comparison stops the check before the names comparison):

1. **Derived names in the new spelling (D-0141, D-0153).** The build now derives `--אױסדרוק`,
   `--אױסצוג־לענג`, `אױבערשט`, `װאָרט`, `אָפֿט־װערטער` … with the ligatures ױ and װ; the expected file
   had `אוי` and `וו`. Columns pad one space more where a label is one letter shorter.
2. **JSON key order.** `JSONEncoder.sortedKeys` now puts `צאָל` before `װאָרט` (U+05F0 sorts after
   U+05E6), so the two `--דזשסאָן` blocks and `טאָטאַל` reorder their keys.
3. **The transcript script was stale too.** `Examples/cli/transcript.sh` typed `--אויסדרוק` and
   `--אויסצוג־לענג` (two letters), which the new build rejects: three steps ended in
   `Error: Unknown option '--אויסדרוק'. Did you mean '--אױסדרוק'?` and `[exit 64]` instead of
   their results.

## 2. How the expected transcript is made

No script generates `Examples/cli/expected-transcript.txt`. It was captured from the first
Yiddish run and committed by hand in `5255be2e` (tasks 0151 to 0153), and it is accepted only
through `scripts/examples/transcript_names.py` (Q19), which W09a.8 runs: the English transcript
with the derived names replaced must equal it line by line, with runs of spaces collapsed and JSON
blocks compared as values. `Examples/cli/transcript.sh` is likewise hand-written (the Yiddish copy
of `mode-a/run-transcript.sh`).

The file cannot be produced from the English transcript by that mapping alone: the mapping is
exact only up to column padding and JSON key order (it compares with spaces collapsed and JSON
parsed), so a derived file is not byte-equal to the build's output. Derived against captured,
after step 3 below: 22 differing lines, all padding, JSON key order, and the one wrap of task 0154
(scratch `derived-vs-yiddish.diff`). So the file is regenerated the way check-8 itself runs the
transcript (`build.sh cli mode-b`, then `transcript.sh <exe>` in a scratch directory with a fresh
copy of `Samples/`), and accepted only because `transcript_names.py` passes on it.

## 3. Change 1: the transcript script and the expected transcript in the new spelling

- `Examples/cli/transcript.sh`: the three flag arguments `--אויסדרוק` (twice), `--אויסצוג־לענג`
  written as the build derives them, `--אױסדרוק`, `--אױסצוג־לענג` (U+05F1). Nothing else.
- `Examples/cli/expected-transcript.txt`: the output of that script against the Yiddish build
  of the committed sources (92 diff lines against the old file: the names in the new spelling,
  the padding, the JSON key order, and the three steps that now run).

After change 1: **W09a.9 PASS.** **W09a.8 FAIL**, now on exactly one place, task 0154's:

```
differs: block '$ טעקסט־געצײַג פֿאַרוואַנדלען --help', line 7:
  English ' <סטיל> דער סטיל צו פֿאַרוואַנדלען אין: אױבערשט, נידעריקער, טיטל,'
  Yiddish ' <סטיל> דער סטיל צו פֿאַרוואַנדלען אין: אױבערשט, נידעריקער,'
```
