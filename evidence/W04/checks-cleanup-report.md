# W04 scripts: fixture build-output cleanup

Scripts edited (in /Users/yankee/Documents/Projects/gikh/.worktrees/w04-checks/scripts/checks/): W04.3, W04.4, W04.4b, W04.5, W04.6. Same change in each: a `cleanup_fixtures` function that removes every `.build` and `.swiftpm` directory under `$ROOT/Tests/Fixtures/W04/builds/` (`find ... -prune -exec rm -rf`), called from the EXIT trap before the temp directory is removed, so it runs after pass or failure. The existing `rm -rf .../.build` at the start is kept. W04.6's snapshot still prunes `.build` as plan 7 says and ignores empty directories; `.swiftpm` is removed at exit as well. Nothing else changed. W04.4b: edited identically, NOT run.

Diff (identical block in each script, replacing the old `trap` line; the full diff is the same hunk 5 times, only the old trap line differs by variable name WORK or W):
```diff
13c13,21
< trap 'rm -rf "$WORK"' EXIT
---
> FIXB="$ROOT/Tests/Fixtures/W04/builds"
> # Build output left under the fixtures (.build, and Xcode's .swiftpm) must not outlive the check:
> # Tests/ is a lock root. Runs on every exit path.
> cleanup_fixtures() {
>     [ -d "${FIXB:?}" ] || return 0
>     find "${FIXB:?}" \( -name .build -o -name .swiftpm \) -type d -prune -exec rm -rf {} + 2>/dev/null
>     return 0
> }
> trap 'cleanup_fixtures; rm -rf "${WORK:?}"' EXIT
```

## Real run (GIKH_ROOT=/Users/yankee/Documents/Projects/gikh/.worktrees/w04-impl, NO_COLOR=1)
- W04.1: `6 goldens type-check against the prelude modules`
- W04.2: `negative control: problems.yaml was refused with exit 1`
- W04.3: `source map verified: 65 entries, 10 keyword/module entries exact, every Mode C token mapped, one directive line, 15 lines`
- W04.4: `the Mode B hello printed exactly expected-output.txt through swift build (no new warnings) and gikh compile; nothing left behind`
- W04.5: `gikh reported the error at .gikh:4:23 with the Yiddish names; xcodebuild reported it at main.gikh:13`
- W04.6: `all five fixture builds behaved as required and left every file outside .build/ unchanged`
All exit 0. W04.4b not run.

## Leftovers
`find Tests Spikes scripts -name .build -o -name .swiftpm` in the impl tree: empty before, empty after each script and after all six.
`python3 -I scripts/testlock.py verify --tree-only` after the runs: exactly 7 problems, all "locked file changed without a manifest update": Spikes/README.md, Spikes/compile-hello/hello.gikh, Spikes/plugin-hello/Sources/hello/main.gikh, and Tests/Fixtures/W04/builds/{error-app,hello-app}/{build.sh,project.yml}. Nothing else.

## Failure path
Scratch copy of the impl tree (no .git/.jj/.build) under the job tmp dir, with hello-package/expected-output.txt replaced by "wrong". W04.4 built everything, then failed with `the swift-built hello prints something other than expected-output.txt` (exit 1). Afterwards no `.build` or `.swiftpm` existed under the scratch Tests/ or Spikes/. The scratch copy was deleted.

## Default root
With GIKH_ROOT unset and cwd /tmp, the scratch copy's `scripts/checks/W04.4.sh` derived its root from `scripts/checks/../..` (it found that copy's fixtures and failed on the "wrong" expected output), so the default works.

VERDICT: CLEANUP ADDED, ALL SIX PASS
