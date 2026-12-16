# W09 evidence lane: the English originals' evidence (W09x.2, W09x.3) and task 0150 (W09e.5)

Workspace `.worktrees/w09-evidence`, parent `synkutpo 063cdac6` (Task 0213 review). Run
2026-12-15. Model: claude-opus-5-5.

## Summary

| Check | Before | After (committed state) | What is left |
|---|---|---|---|
| W09a.2 | FAIL: transcript differs from expected-transcript.txt | FAIL (unchanged) | fresh evidence is ready (passes when placed); held back only because the build log names the home directory: a decision, or the lock change below |
| W09a.3 | FAIL: mode-a.sha256 differs from the evidence's | FAIL (unchanged) | passes with the same evidence (it reads only `mode-a-sources.sha256`) |
| W09b.2 | FAIL: evidence sha differs | FAIL | the screen (launch log, screenshot) and the home-path decision |
| W09b.3 | FAIL: evidence sha differs | FAIL | passes once W09b.2's evidence is committed |
| W09c.2 | FAIL: evidence sha differs | FAIL | as W09b.2 |
| W09c.3 | FAIL: evidence sha differs | FAIL | as W09b.3 |
| W09d.2 | FAIL: evidence sha differs | FAIL | as W09b.2 |
| W09d.3 | FAIL: evidence sha differs | FAIL | as W09b.3 |
| W09e.2 | FAIL: evidence sha differs | FAIL | as W09b.2 |
| W09e.3 | FAIL: evidence sha differs | FAIL | as W09b.3 |
| W09e.5 | FAIL: 51 Latin-letter tokens in 10 files (all in `Harness/main.gikh:1-5`) | **PASS** | nothing (task 0150 done; its last point, the viewer's English evidence, is W09e.2 above) |

With the fresh evidence copied into `evidence/W09/<app>/` (not committed; restored afterwards),
all ten .2/.3 checks passed: W09a.2 and W09a.3 honestly; W09b.2 to W09e.2 only because the
committed launch logs and screenshots from the earlier original are still there and the check
cannot tell. Those five GUI passes are not counted.

## Step 0: state before any change

`python3 -I scripts/testlock.py verify` at the parent already reports 62 problems (locked files
changed without a manifest update, e.g. `Tests/Fixtures/W06/corpus/rewrites.gikh.expected`,
`Tests/GikhCoreTests/W02_0_LexiconLoading.swift`; unlocked held suites under
`Tests/Fixtures/T0204/`, `T0206/`, `T0210/`). This lane did not cause them and touched nothing
under `Tests/`, `scripts/` or `Spikes/`; the runner's LOCK, LOCK-PINNED and LOCK-AFTER lines fail
for that reason on every run. The verifier's output after the lane's work is identical to before
(63 lines, `diff` empty).

Exact failure lines before (`NO_COLOR=1 GIKH_MODE_A_DIR=<main checkout>/.mode-a scripts/check.sh --only <ID>`):

- W09a.2: `evidence/W09/cli/mode-a-transcript.txt differs from Examples/cli/mode-a/expected-transcript.txt`
- W09a.3: `Examples/cli/mode-a.sha256 differs from evidence/W09/cli/mode-a-sources.sha256: the committed .gikh is not the original that was seen running; redo W09a.2's evidence (§1.4)`
- W09b.2, W09c.2, W09d.2, W09e.2: `evidence/W09/<app>/mode-a-sources.sha256 differs from Examples/<app>/mode-a.sha256: the evidence is of another original (§1.4: redo the evidence)`
- W09b.3, W09c.3, W09d.3, W09e.3: `Examples/<app>/mode-a.sha256 differs from evidence/W09/<app>/mode-a-sources.sha256: the committed .gikh is not the original that was seen running; redo W09<x>.2's evidence (§1.4)`
- W09e.5: `the English scan of Examples/viewer finds Latin letters: 51 Latin-letter tokens in 10 files (first: Harness/main.gikh:1:6: Command (comment))`

In every .3 check the steps before the evidence comparison passed: to-english is cmp-identical to
`.mode-a/<app>` and every hash matches `mode-a.sha256`. Only the evidence is stale.

## Step 1: task 0150 (W09e.5)

All 51 tokens were in the five-line English header of `.mode-a/viewer/Harness/main.swift` (build
instructions with `swiftc`, file paths, and an exit-status note); every other comment of the
viewer's originals was already Yiddish. The header was reworded in Yiddish (YIVO, the comment
convention of the viewer's other comments: ײ as one letter, וו apart; the type names as they are
in Mode B: סינטאַקס־אױסהײבער, שליסלװאָרט־ליסטע; file paths and the compiler's flags left out,
nothing reads them; still five lines so no line number moves). Backup of `.mode-a/` before any
change: `$CLAUDE_JOB_DIR/tmp/w09-evidence/mode-a-backup/`.

Then the viewer was converted again as W09x.3 (3b) converts it: `gikh to-yiddish` of
`.mode-a/viewer/Sources` and `Harness` with a copy of `Examples/viewer/לעקסיקאן.yaml` and
`--module GikhViewer`, then `gikh fmt`. Result: the nine `Sources/` files byte-identical to the
committed ones; only `Harness/main.gikh` changed (lines 1 to 5); the dictionary copy unchanged.
`gikh to-english` of the new `Harness/` is cmp-identical to the new original; its SHA-256
replaces the `Harness/main.swift` line of `Examples/viewer/mode-a.sha256`.

- W09e.5: **PASS**. W09e.3: everything up to the evidence comparison passes (Sources 9 files,
  Harness 1 file cmp-identical to `.mode-a/viewer`); then the stale-evidence line as before.
- `gikh verify Examples`: `verified 47 files: no problems`.
- Commit `rkwsnsup` (b388eaba).

## Step 2: `.mode-a` dictionaries

`.mode-a/charts/לעקסיקאן.yaml` (`״וועטער־אָפּלײענונג`) and `.mode-a/viewer/לעקסיקאן.yaml`
(`עפֿענען־אויסוואַל()`) were in the old spelling; both are now copies of `Examples/<app>/`'s
(swiftdata was already equal; cli and swiftui have no project dictionary). Other files of
`.mode-a/<app>` (CHECKLIST.md, SCREENS.md, the viewer's SYMBOLS.md and project.yml) also differ
from `Examples/`; no check reads them from `.mode-a`, so they were left alone.
`scripts/examples/mode-a.sh <dir>` regenerates the whole set if the orchestrator wants it fresh.

## Step 3: fresh evidence (no screen)

Made with the repository's own scripts, into `$CLAUDE_JOB_DIR/tmp/w09-evidence/ev/<app>/`:

- `mode-a-build.log`: `scripts/examples/build.sh <app> mode-a` (the step W09x.2's rebuild path
  runs), for all five apps. Each: `** BUILD SUCCEEDED **`, no diagnostic on a `.swift` file, the
  only `warning:` line is Xcode's allowed appintentsmetadataprocessor note (none for cli).
- `mode-a-sources.sha256`: a copy of `Examples/<app>/mode-a.sha256` (what the rebuild path does;
  build.sh had checked every regenerated source against it).
- cli `mode-a-transcript.txt`: `Examples/cli/mode-a/run-transcript.sh <product>` run in a scratch
  directory holding a copy of `Examples/cli/Samples`; byte-identical to
  `Examples/cli/mode-a/expected-transcript.txt`; it prints its directory as `<run>`, no private path.

**Not committed:** every build log names the checkout's absolute path, which includes the home
directory and so the account name (cli: 749 occurrences in 440 lines). `build.sh` and
`check-2.sh` do not scrub, and the lane's rule is "scrubbed by the script that makes them or the
problem is reported, never committed as is". (The logs committed under D-0146 have the same
property; the user approved those "as it is", and I8 had said that they hold the account name.
Whether that ruling covers the regenerated set is the decision asked for below.)

## Step 4: why the GUI evidence cannot be made with the check as it is

W09x.2 with `GIKH_REBUILD=1` first checks the committed evidence and exits on the stale
`mode-a-sources.sha256`, before it ever builds or launches. So the check meant to make the fresh
screenshots cannot run while the committed ones are stale. Two ways out:

- **A, the proposed lock change** (`evidence/W09/evidence-proposed-lock-change/`, not applied):
  with `GIKH_REBUILD=1` the committed set is not checked first; the fresh build log is scrubbed
  (`<root>`, `~`) by the check; the cli transcript runs in a directory with `Samples/` (the
  rebuild path's other defect, already noted under I8). Trial on cli with a scratch copy of
  `scripts/examples/` (non-GUI): exit 0, build log with 0 `/Users/` and 440 `<root>` lines,
  transcript identical; `trial-cli.log` there.
- **B, no lock change:** commit the fresh build log and `mode-a-sources.sha256` first (the
  committed precheck then passes on the stale screenshot), run the rebuild path, then replace the
  launch log and screenshot in the next commit. The build log is then the unscrubbed one, so B
  needs the decision that D-0146 covers it. B leaves one commit whose screenshot is stale.

## What the orchestrator must run on the screen (after A is applied)

For each GUI app, with an unlocked screen, Screen Recording and Accessibility, from the tree:

    NO_COLOR=1 GIKH_REBUILD=1 GIKH_GUI_LOCK=<the GUI queue's lock dir> GIKH_EVIDENCE_OUT=<scratch>/ev \
      bash scripts/checks/W09b.2.sh        # then W09c.2.sh, W09d.2.sh, W09e.2.sh

Each writes `<scratch>/ev/<app>/`: `mode-a-build.log` (scrubbed), `mode-a-sources.sha256`,
`mode-a-launch.log` (`still running after 10s`), `mode-a-main.png` (`ui shot` of the app's own
window; the viewer opened on a copy of its sample, never the open panel). Look at each PNG, copy
the four files into `evidence/W09/<app>/`, commit (the user commits screenshots, or approves). For
cli, no screen: the same command for `W09a.2.sh` without `GIKH_GUI_LOCK` gives the three cli files.
Then `scripts/check.sh --only W09` : the ten .2/.3 checks should pass.

## Leftovers seen

- `evidence/W09/<app>/mode-a-build-tail.log`, `evidence/W09/cli/mode-a-run-transcript.log` and the
  `evidence/W09/<app>/mode-a/` directories belong to the earlier evidence set; no check reads
  them; they should go with the next evidence commit.
- task `0150` can be closed when W09e.2's evidence is in (its last point).

## Step 5: the viewer's and the shared W09 checks after the change

`scripts/check.sh --only W09e` and `--only W09.` at `b388eaba` (the report files uncommitted):

| Check | Result | Note |
|---|---|---|
| W09e.1, .4, .5, .6, .7, .10, .12 | PASS | .5 newly |
| W09e.2, .3 | FAIL | stale evidence, as above |
| W09e.8, .9 | FAIL (NOT RUN) | GUI, no `GIKH_GUI_LOCK` |
| W09e.11 | FAIL | 8 source lines resolve differently, as before this lane (PROGRESS.md: ".11 (8 lines)") |
| W09.0, W09.0b, W09.1, W09.13 | PASS | read `.mode-a/viewer` with the new header and its dictionary |

The .2/.3 checks of cli, swiftui, charts and swiftdata were run twice (the baseline, and with
the fresh evidence placed); this lane changed nothing those apps' other checks read.
