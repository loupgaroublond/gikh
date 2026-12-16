# Review: proposed lock change to `scripts/examples/check-2.sh` (W09x.2)

Independent review of `evidence/W09/evidence-proposed-lock-change/` (lane w09-evidence, commit
`zlpwxosz` b402b3fa). Reviewer: claude-opus-5-5, workspace `.worktrees/w09-evidence`, 2026-12-16.
One round. Read: CLAUDE.md, the handover's test-locking/review rules, `evidence-lane-report.md`, the
proposal (README, `check-2.diff`, `trial-cli.log`), `scripts/examples/check-2.sh`, `lib.sh`,
`check-3.sh`, `scripts/checks/W09a.2.sh` … `W09e.2.sh`, `W09a.3.sh`, `scripts/check.sh`,
`Examples/cli/mode-a/run-transcript.sh`.

## Findings

### F1 (BLOCKING): with `GIKH_REBUILD=1` the full runner passes W09x.2 without valid committed evidence

The proposal wraps the whole committed-evidence block in `if [ "${GIKH_REBUILD:-0}" != "1" ]`.
`scripts/check.sh` neither sets nor clears `GIKH_REBUILD`, so it reaches every check from the
caller's environment. With the proposal applied, `GIKH_REBUILD=1 scripts/check.sh` runs W09a.2 as
a pure rebuild: it never looks at `evidence/W09/cli/`, and on a good rebuild it exits 0, printing
the check's name, which claims `evidence/W09/cli/mode-a-sources.sha256 equals
Examples/cli/mode-a.sha256`. That claim is then false. Run (working copy, proposal applied, the
committed cli evidence stale):

    NO_COLOR=1 GIKH_REBUILD=1 GIKH_CHECK_LOG_DIR=<scratch>/clogs scripts/check.sh --only W09a.2
    PASS W09a.2 the Mode A original of cli built without warnings and ran its transcript, and evidence/W09/cli/mode-a-sources.sha256 equals Examples/cli/mode-a.sha256

(The LOCK lines failed too, but that is the 64 problems already present at the parent. The lane
report documents them, and this change does not cause them.) The same happens for b–e when
`GIKH_GUI_LOCK` is also set and a screen is available. Today's script has no such hole, because in
rebuild mode it requires the committed set first. That is exactly why it cannot produce fresh
evidence while the committed set is stale. The .3 checks would still fail on the stale
`mode-a-sources.sha256`, but a .2 PASS line that is not true is a check passing wrongly, so this
blocks.

**Fix (the changed diff below):** do not skip the committed-evidence check. Move it, unchanged,
after the rebuild block. In normal mode the rebuild block is skipped, so the order of steps and
every message are the same as today. In rebuild mode the fresh evidence is written to
`GIKH_EVIDENCE_OUT` first. Then the committed set is checked, and the run fails while that set is
stale. So the rebuild mode produces evidence, and it never passes against the repository. The
procedure is unchanged: copy the fresh files in, commit them, and rerun without `GIKH_REBUILD`.
The lane report's instruction that the rebuild run "exits 0" becomes "writes the four files and
fails on the stale committed set until they are copied in".

### F2 (note): change (2), the scrub, is correct and touches only paths

- It runs after `PRODUCT` has been read from the log's last line, so `PRODUCT` keeps the real path
  that the transcript and launch use. Only the file is rewritten.
- It replaces `$ROOT` and then `$HOME`. `check_build_log` reads only `** BUILD SUCCEEDED **`,
  `\.swift:N:N: (warning|error)`, a compile-step name and `warning:` lines, so no rule depends on a
  path. W09x.3 (`check-3.sh`) reads only `mode-a-sources.sha256`. Nothing else compares the build
  log.
- It fails safe: if `$ROOT` is a symlinked path that xcodebuild prints resolved, the `$HOME` pass or
  the `grep -q "$HOME"` guard catches it. `$HOME` used as a regex can only over-match, which is
  also the safe direction.
- Edge case, not blocking: an empty `HOME` would make `str.replace("", "~")` insert `~` between
  every character, and then the guard fails the run. The run fails loudly; it never passes wrongly.
- Measured on a clean scratch build: 0 `/Users/`, 440 `<root>` lines, no account name, and no
  e-mail address in the log.

### F3 (note): change (3), `Samples/`, is right

`run-transcript.sh` exits with `no Samples/ in …` unless `Samples/` is in the current directory.
Its own header says the caller runs it as `cd $WORK/run && bash run-transcript.sh <executable>`
with a fresh copy of `Samples/`, which is exactly what the change does. The script writes only into
`$WORK/run`, which is removed on exit. The transcript prints the directory as `<run>`, and the
output was byte-identical to `expected-transcript.txt` in every run.

### F4 (note): the reasons

Reasons 2 and 3 are accurate. Reason 1 is accurate about the defect, but the remedy it states ("the
change checks the committed set only when `GIKH_REBUILD` is not 1") is what causes F1. "What it does
not change" is true for the default path, which I verified byte for byte below, but it leaves out
that the rebuild path stops vouching for the committed files that the check's name speaks of.

A pre-existing limitation, outside this change: W09b–e.2 in normal mode pass on a matching
`mode-a-sources.sha256` together with an old screenshot and launch log. The check cannot tell that
they are stale (row `gui-sha-matched` below; the lane report already says this). It is the same
before and after the change.

## What I ran

All runs were in the foreground with a Python time-limit wrapper. There was no GUI: no app was
launched and no screenshot was taken. Scratch files were under `$CLAUDE_JOB_DIR/tmp/rev-check2/`.
Three script versions were run against the same scratch copy of the tree (`GIKH_ROOT=<scratch
tree>`, rsync of the workspace without `.build`, `.jj`, `.git`):

- `orig`: today's `check-2.sh`
- `new`: the proposal (`check-2.diff` applied cleanly with `patch -p1`)
- `alt`: the changed diff below

Normal mode (no `GIKH_REBUILD`), with the last line and exit code of `orig`. In every row the output
of `new` and of `alt` was compared with `cmp` against `orig`'s full output:

| Case | orig result | new = orig | alt = orig |
|---|---|---|---|
| cli, committed (stale) evidence | `evidence/W09/cli/mode-a-transcript.txt differs from …expected-transcript.txt`, EXIT 1 | identical | identical |
| swiftui, committed (stale) | `…mode-a-sources.sha256 differs from Examples/swiftui/mode-a.sha256 …`, EXIT 1 | identical | identical |
| viewer, committed (stale) | same line for viewer, EXIT 1 | identical | identical |
| cli, fresh evidence placed | `W09a.2: the Mode A original built … Examples/cli/mode-a.sha256`, EXIT 0 | identical | identical |
| cli, transcript tampered (a line appended) | `…mode-a-transcript.txt differs …`, EXIT 1 | identical | identical |
| cli, sources hash tampered (first character) | `…mode-a-sources.sha256 differs from Examples/cli/mode-a.sha256 …`, EXIT 1 | identical | identical |
| swiftui, sha set to match (gui-sha-matched) | `W09b.2: … launched (log, screenshot) …`, EXIT 0 (pre-existing, see F4) | identical | identical |
| swiftui, screenshot missing | `…mode-a-main.png does not exist (the screenshot is GUI evidence)`, EXIT 1 | identical | identical |
| swiftui, launch log missing | `…mode-a-launch.log does not exist`, EXIT 1 | identical | identical |
| swiftui, screenshot truncated to 100 bytes | `…mode-a-main.png: … smaller than 100x100 or blank (unreadable image)`, EXIT 1 | identical | identical |

Rebuild mode, cli (`NO_COLOR=1 GIKH_REBUILD=1 GIKH_EVIDENCE_OUT=<scratch> bash scripts/checks/W09a.2.sh`):

| Version, tree | Result |
|---|---|
| `new`, working copy, committed stale | EXIT 0: `rebuilt: the transcript equals …`, `evidence: <scratch>/ev/cli`, final W09a.2 line. 3 files; transcript and sha cmp-identical to the expected ones; 0 `/Users/` in the log. **This is F1.** |
| `new`, via `scripts/check.sh --only W09a.2`, committed stale | `PASS W09a.2 …` (F1) |
| `alt`, working copy, committed stale | the build and transcript succeed; `evidence: <scratch>/ev2/cli (copy into evidence/W09/cli/)`; then `evidence/W09/cli/mode-a-transcript.txt differs from Examples/cli/mode-a/expected-transcript.txt`, EXIT 1. The 3 fresh files are written; transcript identical; 0 `/Users/` |
| `alt`, scratch tree with the fresh set placed | rebuild OK, then `mode-a-transcript.txt equals …`, `mode-a-sources.sha256 equals …`, final W09a.2 line, EXIT 0. Clean build log: 0 `/Users/`, 440 `<root>`, 0 occurrences of the account name, no e-mail address |

Unchanged `.3` for cli, against the fresh set in the scratch tree
(`GIKH_ROOT=<scratch tree> GIKH_MODE_A_DIR=<main checkout>/.mode-a bash scripts/checks/W09a.3.sh`):
EXIT 0, `W09a.3: to-english reproduces the Mode A originals byte for byte (0 ambiguous, 0 warnings)
and to-yiddish gives the committed .gikh back`.

After the runs: `jj restore scripts`; `jj diff --stat scripts` was empty. The working copy holds
only this report.

## The changed diff

This replaces `evidence/W09/evidence-proposed-lock-change/check-2.diff`. Changes (2) and (3) are
kept verbatim. Change (1) moves the committed-evidence block, byte for byte, after the rebuild block
instead of skipping it in rebuild mode.

```diff
--- a/scripts/examples/check-2.sh
+++ b/scripts/examples/check-2.sh
@@ -83,27 +83,6 @@
     echo "$(basename "$1"): $info"
 }
 
-[ -d "$EV" ] || fail "evidence/W09/$APP/ does not exist: the Mode A evidence run (W09$LETTER.2, the GUI queue) has not been recorded"
-[ -f "$EV/mode-a-build.log" ] || fail "evidence/W09/$APP/mode-a-build.log does not exist (a full xcodebuild log of the original; the -tail.log files are not enough)"
-check_build_log "$EV/mode-a-build.log" || fail "evidence/W09/$APP/mode-a-build.log: $(check_build_log "$EV/mode-a-build.log" | tail -n 1)"
-if [ "$APP" = "cli" ]; then
-    [ -f "$EX/mode-a/expected-transcript.txt" ] || fail "Examples/cli/mode-a/expected-transcript.txt does not exist"
-    [ -f "$EV/mode-a-transcript.txt" ] || fail "evidence/W09/cli/mode-a-transcript.txt does not exist"
-    cmp -s "$EV/mode-a-transcript.txt" "$EX/mode-a/expected-transcript.txt" \
-        || { diff "$EX/mode-a/expected-transcript.txt" "$EV/mode-a-transcript.txt" | head -n 10; fail "evidence/W09/cli/mode-a-transcript.txt differs from Examples/cli/mode-a/expected-transcript.txt"; }
-    echo "mode-a-transcript.txt equals Examples/cli/mode-a/expected-transcript.txt"
-else
-    [ -f "$EV/mode-a-launch.log" ] || fail "evidence/W09/$APP/mode-a-launch.log does not exist"
-    grep -q 'still running after 10s' "$EV/mode-a-launch.log" || fail "evidence/W09/$APP/mode-a-launch.log does not say the app was still running after 10s"
-    [ -f "$EV/mode-a-main.png" ] || fail "evidence/W09/$APP/mode-a-main.png does not exist (the screenshot is GUI evidence)"
-    check_png "$EV/mode-a-main.png" || fail "evidence/W09/$APP/mode-a-main.png: $(check_png "$EV/mode-a-main.png" | tail -n 1)"
-    echo "mode-a-launch.log: the app stayed up 10 s"
-fi
-[ -f "$EV/mode-a-sources.sha256" ] || fail "evidence/W09/$APP/mode-a-sources.sha256 does not exist (the hashes of the sources that were built and launched, §1.4)"
-cmp -s "$EV/mode-a-sources.sha256" "$EX/mode-a.sha256" \
-    || fail "evidence/W09/$APP/mode-a-sources.sha256 differs from Examples/$APP/mode-a.sha256: the evidence is of another original (§1.4: redo the evidence)"
-echo "mode-a-sources.sha256 equals Examples/$APP/mode-a.sha256"
-
 if [ "${GIKH_REBUILD:-0}" = "1" ]; then
     if [ "$APP" != "cli" ]; then
         gui_required        # M8: no lock named, no GUI; the lock itself is taken after the build (S4)
@@ -113,6 +92,15 @@
     status=$?
     [ "$status" -eq 0 ] || { tail -n 20 "$EVID/mode-a-build.log"; fail "build.sh $APP mode-a failed: $(grep -v '^[[:space:]]*$' "$EVID/mode-a-build.log" | tail -n 1)"; }
     PRODUCT="$(grep -v '^[[:space:]]*$' "$EVID/mode-a-build.log" | tail -n 1)"
+    # Public repository: the log names no home directory (the account name); the rules of
+    # check_build_log do not depend on paths.
+    python3 -I - "$EVID/mode-a-build.log" "$ROOT" "$HOME" <<'PYTHON' || fail "cannot scrub the build log"
+import sys
+p, root, home = sys.argv[1:4]
+text = open(p, encoding="utf-8", errors="replace").read().replace(root, "<root>").replace(home, "~")
+open(p, "w", encoding="utf-8").write(text)
+PYTHON
+    grep -q "$HOME" "$EVID/mode-a-build.log" && fail "the scrubbed build log still names the home directory"
     check_build_log "$EVID/mode-a-build.log" || fail "the rebuilt Mode A: $(check_build_log "$EVID/mode-a-build.log" | tail -n 1)"
     # The sources just built are exactly mode-a.sha256's (build.sh checked the hashes; here also the
     # count), so that file is this run's mode-a-sources.sha256.
@@ -123,7 +111,8 @@
     cp "$EX/mode-a.sha256" "$EVID/mode-a-sources.sha256"
     if [ "$APP" = "cli" ]; then
         [ -f "$EX/mode-a/run-transcript.sh" ] || fail "Examples/cli/mode-a/run-transcript.sh does not exist"
-        (cd "$WORK" && bash "$EX/mode-a/run-transcript.sh" "$PRODUCT") > "$EVID/mode-a-transcript.txt" 2> "$WORK/rt.err" \
+        rm -rf "$WORK/run" && mkdir -p "$WORK/run" && cp -R "$EX/Samples" "$WORK/run/" || fail "cannot copy Examples/cli/Samples"
+        (cd "$WORK/run" && bash "$EX/mode-a/run-transcript.sh" "$PRODUCT") > "$EVID/mode-a-transcript.txt" 2> "$WORK/rt.err" \
             || { cat "$WORK/rt.err"; fail "Examples/cli/mode-a/run-transcript.sh failed"; }
         cmp -s "$EVID/mode-a-transcript.txt" "$EX/mode-a/expected-transcript.txt" \
             || { diff "$EX/mode-a/expected-transcript.txt" "$EVID/mode-a-transcript.txt" | head -n 10; fail "the rebuilt Mode A's transcript differs from Examples/cli/mode-a/expected-transcript.txt"; }
@@ -150,4 +139,28 @@
     fi
     echo "evidence: $EVID (copy into evidence/W09/$APP/)"
 fi
+
+# The committed evidence is checked in both modes, after the rebuild (lane w09-evidence, review
+# 2026-12-15): GIKH_REBUILD=1 writes fresh evidence to GIKH_EVIDENCE_OUT even when the committed
+# set is stale, but the check passes only on a committed set that passes.
+[ -d "$EV" ] || fail "evidence/W09/$APP/ does not exist: the Mode A evidence run (W09$LETTER.2, the GUI queue) has not been recorded"
+[ -f "$EV/mode-a-build.log" ] || fail "evidence/W09/$APP/mode-a-build.log does not exist (a full xcodebuild log of the original; the -tail.log files are not enough)"
+check_build_log "$EV/mode-a-build.log" || fail "evidence/W09/$APP/mode-a-build.log: $(check_build_log "$EV/mode-a-build.log" | tail -n 1)"
+if [ "$APP" = "cli" ]; then
+    [ -f "$EX/mode-a/expected-transcript.txt" ] || fail "Examples/cli/mode-a/expected-transcript.txt does not exist"
+    [ -f "$EV/mode-a-transcript.txt" ] || fail "evidence/W09/cli/mode-a-transcript.txt does not exist"
+    cmp -s "$EV/mode-a-transcript.txt" "$EX/mode-a/expected-transcript.txt" \
+        || { diff "$EX/mode-a/expected-transcript.txt" "$EV/mode-a-transcript.txt" | head -n 10; fail "evidence/W09/cli/mode-a-transcript.txt differs from Examples/cli/mode-a/expected-transcript.txt"; }
+    echo "mode-a-transcript.txt equals Examples/cli/mode-a/expected-transcript.txt"
+else
+    [ -f "$EV/mode-a-launch.log" ] || fail "evidence/W09/$APP/mode-a-launch.log does not exist"
+    grep -q 'still running after 10s' "$EV/mode-a-launch.log" || fail "evidence/W09/$APP/mode-a-launch.log does not say the app was still running after 10s"
+    [ -f "$EV/mode-a-main.png" ] || fail "evidence/W09/$APP/mode-a-main.png does not exist (the screenshot is GUI evidence)"
+    check_png "$EV/mode-a-main.png" || fail "evidence/W09/$APP/mode-a-main.png: $(check_png "$EV/mode-a-main.png" | tail -n 1)"
+    echo "mode-a-launch.log: the app stayed up 10 s"
+fi
+[ -f "$EV/mode-a-sources.sha256" ] || fail "evidence/W09/$APP/mode-a-sources.sha256 does not exist (the hashes of the sources that were built and launched, §1.4)"
+cmp -s "$EV/mode-a-sources.sha256" "$EX/mode-a.sha256" \
+    || fail "evidence/W09/$APP/mode-a-sources.sha256 differs from Examples/$APP/mode-a.sha256: the evidence is of another original (§1.4: redo the evidence)"
+echo "mode-a-sources.sha256 equals Examples/$APP/mode-a.sha256"
 echo "W09$LETTER.2: the Mode A original built without warnings and $([ "$APP" = cli ] && echo "ran its transcript" || echo "launched (log, screenshot)"), and its hashes are Examples/$APP/mode-a.sha256"
```

VERDICT: APPROVE WITH CHANGES
