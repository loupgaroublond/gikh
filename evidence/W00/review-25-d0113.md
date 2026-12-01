# Review 25: lock change D-0113, `scripts/examples/w09-0.sh` (check W09.0)

Reviewer: reviewer-d0104 (independent; did not write the change; reviewed this script for D-0104).
Date: 2026-12-01.

- Current file (head `d5c78a8`): SHA-256 `5ef35d2c62e5fc29d189845a13437dbbf95b9a886eb6ce294b23d518ae1142e2`
  (the file of review 21).
- Proposed file: `…/tmp/lockchange-d0113/scripts/examples/w09-0.sh`, SHA-256
  `770f572a70462c3b6120f029dbdd262c2f29f1e9f67fd502d48e6f4e62f79889`.
- `diff`: line 45 becomes five lines: a two-line comment,
  `"$GIKH" target-facts "$W/b" -o "$W/facts.txt" > "$W/tf.log" 2>&1 || { tail -n 5 "$W/tf.log"; note_failure "$APP: gikh target-facts failed"; continue; }`,
  and `to-hybrid` gains `--target-facts "$W/facts.txt"`. Nothing else.
- Method: read D-0096 choices 1 and 2, D-0098, D-0100, the build plugin, the `to-hybrid` and
  `target-facts` commands, the implementer's report §8, and every other caller of `to-hybrid` in
  `scripts/`. I ran nothing: the pass with the proposed file (0 type errors in all five apps, no
  missing word, no `+` line) is taken from `verify-w090-proposed.log`.

## 1. Is the claim true? Yes.

- `Sources/gikh/TranspileCommands.swift:489-497`: `to-hybrid` loads target facts only when
  `--target-facts` is given; otherwise the facts are empty. It does not compute them and prints
  nothing about their absence.
- `Plugins/GikhPlugin/GikhPlugin.swift:103-133`: a real build runs `gikh target-facts` over all the
  target's `.gikh` files and passes `--target-facts` to every `transpile-for-build`. D-0096
  choice 2 says `gikh compile` always runs the prepass.
- The five errors (report §8: swiftui 3, charts 1, viewer 1) are all the `id` requirement written
  in English where a type declares it and in Yiddish where another file uses it. That is exactly
  what the facts carry across files.

## 2. Is it right for the check to do what the plugin does? Yes.

W09.0 asks whether each app's Mode C type-checks. The Mode C that matters is the one a build
compiles, and that one is made with the facts. Without them the check type-checks text that no
build produces, so its five errors say nothing about the apps or the library. The proposed
sequence is the plugin's (prepass over the whole target, then the per-file conversion with the
facts), and locked check W07.11 line 56 already does the same.

**What the change does not cover, and no version of this check would:** `gikh to-hybrid <dir> -o <dir>`
without `--target-facts` is in the tool's usage text, runs without a word of warning, and writes
Mode C that differs from a build's whenever a rule depends on another file of the target. In the
five apps the difference surfaces as compile errors, which is loud. But D-0098's three must-fix
findings were silent changes of meaning that came from reading one file at a time, and the facts
are their fix; so a user who converts a directory by hand this way can, in principle, get Swift
that compiles and means something else. I did not construct such a case. This wants a follow-up
task and a decision: for several inputs without `--target-facts`, `to-hybrid` should refuse, warn
on standard error, or run the prepass itself (the last overturns D-0096 choice 2). It is a defect
of the tool's interface, not something W09.0 should be bent to detect.

## 3. Does the added step weaken any gate? No.

- Type errors: still every file of every app through `tcpf.sh`, still 0 required; the input is now
  the Mode C a build would see. An error that exists only without facts is not an error of the app.
- Missing words and the scan: untouched.
- A failing `target-facts` is a named failure and skips the app (`continue`), exactly as the
  neighbouring `to-yiddish` and `to-hybrid` failures do; the scan then reports "not every app has
  an index store", so the check cannot pass.

## 4. Details

- Quoting: every path is in double quotes; `$W` may hold spaces.
- `set -u`: no new variable; `W`, `GIKH`, `APP` are set before the line.
- Failure message: `<app>: gikh target-facts failed`, after the last five lines of the log.
- Files: `facts.txt` and `tf.log` are in `$W`, beside `b/` and `c/`, not inside either, so the
  facts file is not taken for a source and everything goes with `$WORK` at exit.
- No `--fallbacks` is passed to either command. No app has a `gikh-fallbacks.yaml` today, and the
  two commands agree with each other, so this is consistent; it was so before the change.
- `bash -n` passes.

## 5. So that the helpers are not reopened one by one

The same `to-hybrid` on a directory without facts is in four more helpers under
`scripts/examples/`, all used once an app is converted:

| file | line | what it will do |
|---|---|---|
| `tcpf.sh` | 30 | the per-file type check of a converted app: the same five kinds of error |
| `check-7.sh` | 96 | compares the build's Mode C (made with facts) with `to-hybrid`'s (without): they differ for any app with a cross-file fallback |
| `parity.sh` | 48 | Mode C for the parity comparison, without facts |
| `check-10.sh` | 20 | the fallback report, without the cross-file fallbacks |

(`scripts/checks/W06.7.sh:208` and `W08.1.sh:282` also run it without facts; the second converts
one file to standard output, and I did not look further into the first.) If the answer to §2's
follow-up is "the tool computes or demands the facts itself", these need no edit and today's
change could even be undone; if not, they need the same two lines. That choice should be made
before the first app is converted, in one lock change, not four.

VERDICT: APPLY
