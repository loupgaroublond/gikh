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

## 4. Change 2: task 0154 itself needs a lock change (stopped there)

The decided fix is a one-line rewording of the original's help text in `.mode-a/cli` (the
interpolated value list dropped; prose of 48 characters that always breaks right before
`(values: …)`, in both builds and under any rename). But **W08.1 pins the Mode A sources of the
cli** (`Tests/Fixtures/W08/apps/cli/sources.sha256`, plus three symbol rows of the scan
goldens), so any edit of `.mode-a/cli/Sources` is a lock change. The proposal, with the new
fixture files, the diffs, the reasoning and the cost (the cli stops using `allCases`, `rawValue`,
`\.rawValue` and one `joined(separator:)`; key-path fallbacks 2/2 → 1/1), is in
`evidence/W09/0154-proposed-lock-change/README.md`. **`.mode-a/cli` was not changed**; the edit was
tried on a scratch copy of `.mode-a` only.

The companion change (marked HOLD) holds everything made from that edit by the repository's
own means, ready to land together with the lock change:

- `Examples/cli/Sources/Commands.gikh`: `gikh to-yiddish <trial Mode A> --project <empty copy>
  --module TextTool` then `gikh fmt`: one line differs (line 118), "0 names stay English".
- `Examples/cli/mode-a.sha256`: `shasum -a 256` of the trial Mode A (only Commands.swift changes).
- `Examples/cli/mode-a/expected-transcript.txt` and `evidence/W09/cli/{mode-a-build.log,
  mode-a-sources.sha256, mode-a-transcript.txt}`: from `GIKH_REBUILD=1 GIKH_EVIDENCE_OUT=…
  scripts/checks/W09a.2.sh` against the trial Mode A (the first run's xcodebuild was killed, exit
  137, recorded in `evidence/spurious/20261216T0120Z-t0154-W09a.2-xcodebuild-killed.log`; the
  rerun built). The only transcript change is the `<style>` help (2 lines).
- `Examples/cli/expected-transcript.txt` and `evidence/W09/cli/transcript.txt`: the Yiddish run
  (check-9 with `GIKH_EVIDENCE_OUT`).
- `PROGRESS.md`: the cli's key-path fallback count 2/2 → 1/1 (W09a.10 reads it).

## 5. The table

Each check run as `bash scripts/checks/W09a.N.sh` (one at a time, time-limited). "Trial" =
the companion change with `GIKH_MODE_A_DIR` = the scratch copy of `.mode-a` carrying the
proposed edit (what the tree is once the lock change lands).

| Check | Before (`f302c685`, real `.mode-a`) | After change 1 (`cbe3dcb4`, real `.mode-a`) | Companion change, trial Mode A (`2181b30e`) |
|---|---|---|---|
| W09a.1 | PASS | PASS | PASS |
| W09a.2 | PASS | PASS | PASS |
| W09a.3 | PASS | PASS | PASS |
| W09a.4 | PASS | PASS | PASS |
| W09a.5 | PASS | PASS | PASS |
| W09a.6 | PASS | PASS | PASS |
| W09a.7 | PASS | PASS | PASS |
| W09a.8 | FAIL (transcript differs) | FAIL (task 0154's wrap only) | **PASS** |
| W09a.9 | FAIL (transcript differs) | **PASS** | **PASS** |
| W09a.10 | PASS | PASS | PASS (after the PROGRESS.md count) |
| W09a.12 | PASS | PASS | PASS |

(W09a.11 not run, as the brief says; there is no W09a.13.) At the companion change with the
**real** `.mode-a`, W09a.2 and W09a.3 fail as they must (`Commands.swift` line 118 differs from
the original): that change does not land alone.

At the tip: `python3 -I scripts/testlock.py verify` → "1320 locked file(s) verified";
`swift build` exit 0, no warning; `gikh verify Examples` → "verified 47 files: no problems".

W08.1 was not run as a whole; its cli steps (hash, xcodebuild, three scans with the pinned
inputs) were replicated in scratch on the trial Mode A: the hash and the four symbol rows are the
only differences (`fixtures.diff`). The other four apps are untouched by this change.

## 6. What needs a decision

1. Review and apply the lock change (or choose the `discussion:` alternative, which keeps the three
   symbols and also needs a lock change).
2. Whether `Examples/cli/SYMBOLS.md` drops `allCases`, `rawValue`, `\.rawValue` once they are unused.
3. Task 0154 stays open until then; change 1 can land now (W09a.9 passes with it).

## 7. Second round, after the review's REJECT (`evidence/W09/0154-review.md`)

The first proposal is withdrawn. It removed the cli's `allCases` row, so W08.1 failed on the pinned
E8 anchor in `anchors.txt`, which I had not looked at. The old HOLD change `qmnzyuos` is abandoned.

- **The ruled `discussion:` form does not build in Yiddish.** It was converted and parked as
  `moqssqwr`, not for landing. `build.sh cli mode-b` exits 65: `Commands.gikh:118:37: error:
  cannot find '״אַרגומענט־הילף' in scope`. `ArgumentHelp` and its `init(_:discussion:…)` are not
  selected in `bibliotek/selection.yaml`, so the generated library has no such name, and this lane
  may not touch `bibliotek/`. `to-yiddish` still wrote the names and reported "0 names stay
  English". That may deserve a task.
- **The form used instead:** an explicit `\n` in the help string. The list stays on a line of its
  own, so nothing the line used is lost. The proposal README has the text and the margin (the
  Yiddish list may change from 29 to 26–34 characters before the break could move).
  - English rebuild: BUILD SUCCEEDED.
  - Yiddish build: succeeds.
  - W09a.8 passes: 123 derived names, 184 lines.
- **The lock change is now two hash lines:** the cli's `Commands.swift` and the viewer's
  `Harness/main.swift`. The viewer line is task 0150's, already red at the base. No scan output
  changes, and `anchors.txt` is untouched.

Scratch run: a copy of the tree with `fixtures.patch` applied, and `GIKH_MODE_A_DIR` set to a
copy of `.mode-a` with the edit. Each check ran as `bash scripts/checks/<id>.sh`, one at a time.

| Check | Result |
|---|---|
| W08.1 (whole, all five apps) | PASS |
| W09a.1–.10, .12 | all PASS |
| W09e.1–.7, .10, .12 | all PASS |

In the workspace: `testlock verify` gives 1320 locked files verified; `swift build` exits 0 with no
warning; `gikh verify Examples` reports 47 files with no problems.

PROGRESS.md's key-path count for the cli stays 2/2.
