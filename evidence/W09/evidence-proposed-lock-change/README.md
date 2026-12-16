# Proposed lock change: `scripts/examples/check-2.sh` (W09x.2), not applied

Written by the W09 evidence lane on 2026-12-15. `check-2.diff` beside this file is the whole
change. It needs an independent review before it is applied (the handover's lock-change rule).

## Why

1. **The rebuild path cannot run while the committed evidence is stale.** With `GIKH_REBUILD=1`
   the check first checks the committed `evidence/W09/<app>/` and `fail`s (exit) when
   `mode-a-sources.sha256` differs from `Examples/<app>/mode-a.sha256`, which is exactly the
   situation in which fresh evidence is needed. So W09b.2 to W09e.2's screenshots cannot be made
   with the check that is meant to make them. The change checks the committed set only when
   `GIKH_REBUILD` is not 1.
2. **The build log names the home directory.** `build.sh` builds under `Examples/<app>/.build`,
   so every path in the xcodebuild log begins with the checkout's absolute path, which holds the
   account name (749 occurrences in the cli log of 2026-12-15). The lane's rule is that such logs
   are scrubbed by the script that makes them, or not committed. The change replaces the tree's
   root with `<root>` and `$HOME` with `~` in `$EVID/mode-a-build.log` after the product path has
   been read from it, and fails if `$HOME` is still in it. `check_build_log`'s rules (BUILD
   SUCCEEDED, no diagnostic on a `.swift` file, no other `warning:`, a Swift compile step) do not
   depend on paths, so a scrubbed log is judged exactly as before.
3. **The cli rebuild runs its transcript in a directory without `Samples/`.** `run-transcript.sh`
   refuses to run without `Samples/` in the current directory (`no Samples/ in ...`), but the
   check runs it in `$WORK`, which holds none (noted already under question I8). The change
   copies `Examples/cli/Samples` into `$WORK/run` and runs it there, as the lane did by hand.

## What it does not change

The default path (no `GIKH_REBUILD`) is unchanged: same files, same rules, same messages.
