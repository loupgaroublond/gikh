# Parallel builds investigation (task 0112)

Investigator: parallel-probe (claude-opus-5-5). Started 2026-11-30T05:37Z.
Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0112/`.

## 1. The earlier failures, recovered

Searched the orchestrator transcript and all 132 subagent transcripts for "spurious", "in parallel",
"rerun … alone/pass", "not reproduce", "flak", SwiftPM lock messages and infrastructure-looking
`warning:` lines in tool output; and `evidence/spurious/`, `.worktrees/*/evidence/`.

| # | When (UTC) | Who / where | Command | Exact diagnostic | Status |
|---|---|---|---|---|---|
| F1 | 2026-11-30 ~02:05–02:12 | tests-w07, copy `tmp/t0108/gproto2` (prepared W07.8 lock change), while the same agent ran a second W07.8 in `tmp/t0108/today` from another shell | `GIKH_MODE_A_DIR=/nonexistent GIKH_SAVE_EVIDENCE= NO_COLOR=1 bash scripts/checks/W07.8.sh` (run "r8b") | `FAIL: the English calls built with a warning` | **The only cross-workspace "spurious" failure on record.** Rerun alone at 02:13:34Z passed (exit 0). The log was overwritten by the rerun (`$T/r8b.log`, `$T/logs-r8b/`), and the agent filtered its output to `^english\|^FAIL\|^exit`, so the `warning:` lines themselves are lost. |
| F2 | 2026-11-28 ~03:35 | checks-w01, main checkout (D-0013 era, shared tree) | W01.7 with `NO_COLOR=1` | `lines mentioning the file: none` | Not cross-workspace: the fixture was being edited at that moment in the same checkout. Not reproduced. |
| F3 | 2026-11-28 04:38, 06:02 | impl-w02, impl-w03, main checkout | `swift build` | `Another instance of SwiftPM (PID: …) is already running using '…/.build', waiting …` | Same-tree `.build` lock (D-0013 "collide"); solved by workspaces (D-0024). Not cross-workspace. |
| F4 | 2026-11-30 ~05:20–05:35 | impl-0016, `.worktrees/t0016-impl` | `GIKH_ROOT=$PWD bash scripts/checks/W04.10.sh` ×3 | `no 'error:' line at B/y.gikh:4 in the build output` | Explained, not spurious: ANSI colour codes in diagnostics (task 0111). Reproduced every time; passes with `NO_COLOR=1`. `evidence/spurious/2026-11-30T053511Z-t0016-impl.log`. |

| F5 | 2026-11-30 05:40–06:06 | orchestrator, `.worktrees/checks`, full check run at 6e4243a | `NO_COLOR=1 scripts/check.sh --log evidence/W05/check.log` | W04.5: `the xcodebuild output has no 'error:' line naming error-app/Sources/main.gikh:13: (lines mentioning the file: none)` | During the disk-full window (volume 494 MB free 05:44–05:50Z). Rerun 06:26–07:08Z at load ~350 passed 62/62. `evidence/spurious/2026-11-30T0540Z-checks-W05-W04.5.log`. |
| F6 | 2026-11-30 05:48:48 | impl-w08b | `W08.3.sh` | `No space left on device` writing SwiftSyntax.swiftmodule in the check's mktemp dir | Disk full. `evidence/spurious/20261130T054848Z-impl-w08b.log`. Twelve more "No space left" tool results in agent transcripts, all 05:48–05:58Z. |

Every other mention of "spurious warnings-as-errors" in the transcript (briefs from 02:22Z on, the
handover rule) traces back to F1; no second independent occurrence was found.

What F1 says about the cause, from the script: W07.8 step 2a is
`swift build --package-path "$PKG" --target englishcalls -Xswiftc -warnings-as-errors > english.log 2>&1`;
the step failed in the branch where the build **succeeded** (exit 0) but `grep -q 'warning:'` found a
line. A compiler warning cannot produce that under `-warnings-as-errors` (it would be an error and
the build would fail). So the line came from something that is not a Swift compiler diagnostic:
SwiftPM, SwiftBuild, git, the linker or clang driver. The package in `$PKG` is a fresh copy without
`.build`, so every W07.8 run resolves Yams, swift-syntax and swift-argument-parser through the
user-level SwiftPM repository cache (`Fetching … from cache`, `Creating working copy …`), the same
cache a concurrent run in another copy is using at the same moment.

## 2. Shared state inventory (by reading and by observation)

Method: read `scripts/check.sh`, grepped every `scripts/checks/*.sh`, the test support code, the
sources that start processes, `Package.swift`, the fixtures' `Package.swift`, `project.yml` and
`build.sh`; ran `swift build -v` and `xcrun swiftc -###` on a throwaway package; listed files under
`~/Library` and `/var/folders/…` newer than a marker after a build (no `fs_usage`: needs sudo).

### Per workspace (not shared)

- `swift build` / `swift test` (SwiftBuild backend in 6.4): everything under `<package>/.build/out/`,
  including the module caches: `-module-cache-path …/.build/out/ModuleCache.noindex`,
  `-clang-scanner-module-cache-path …/.build/out/ModuleCache.noindex`,
  `-sdk-module-cache-path …/.build/out/SDKExplicitPrecompiledModules`,
  `…/Intermediates.noindex/SwiftExplicitPrecompiledModules`, the index store, the build database.
- `scripts/check.sh` logs: `$ROOT/.build/check-logs/` (or `GIKH_CHECK_LOG_DIR`).
- `xcodebuild` (fixture `build.sh` files: W04 hello-app, error-app, nested-names, same-name; Spikes
  xcode-*): `-derivedDataPath "$FIXTURE/.build/DerivedData"`, project in `$FIXTURE/.build/xcode`.
  Nothing goes to `~/Library/Developer/Xcode/DerivedData`. Checks run these on temporary copies.
- Fixtures that point at the root by relative path (`../..`, `../../../../..`): resolve inside the
  copy they are run from (the checks copy the root first); W07.8 rewrites `../..` to `$ROOT`.
- Temporary files: all 50 uses in the checks are `mktemp -d` / `mktemp` (unique). The checks that
  run `gikh compile` set `TMPDIR="$WORK/tmp/"`. Tests use `temporaryDirectory/gikh-…-<UUID>`;
  `gikh compile` uses `gikh-compile-<UUID>`, `gikh bridge` `gikh-bridge-<UUID>.err`. No fixed name.
- No test or check has a timeout or a time measurement (grep `timeLimit|timeout|sleep`), so
  machine load can slow runs but cannot by itself fail one (GUI checks excluded).

### Shared between workspaces (user-level)

| State | Path | Who writes it | Concurrency |
|---|---|---|---|
| Clang/Swift implicit module cache | `/var/folders/ds/…/C/clang/ModuleCache` | every plain `xcrun swiftc` without `-module-cache-path`: `gikh compile` (W04.4–W04.9, W05.6), tests W06_3/W06_4 (`swiftc -index-file`, typecheck), checks that call swiftc directly | Designed for concurrent use (lock files + atomic rename); only populated once per SDK/flags, so after the first run it is read-only in practice |
| SwiftPM repository cache | `~/Library/Caches/org.swift.swiftpm/repositories/{Yams,swift-syntax,swift-argument-parser}-*` | every `swift build` in a package without `.build/checkouts`: every check that copies the root or a fixture to a temp dir (W01.*, W04.*, W05.*, W07.2, W07.8, …) | git mirrors, fetched under a file lock; mtime changes on every check run (observed 05:41Z) |
| SwiftPM manifest cache | `~/Library/Caches/org.swift.swiftpm/manifests/manifest.db` (SQLite, WAL) and `ManifestLoading/` | every manifest evaluation | SQLite |
| SwiftPM prebuilts | `~/Library/Caches/org.swift.swiftpm/prebuilts/swift-syntax` | SwiftPM (macro prebuilts) | Unused by this package (no macros); present since 2026-11-27 |
| Manifest compile temp dirs | `$TMPDIR/TemporaryDirectory.XXXXXX` | SwiftPM | unique names |
| URL caches | `~/Library/Caches/swift-build/Cache.db`, `~/Library/Caches/swift-test/Cache.db` | CFNetwork, named after the process | irrelevant to build output |
| App bundle identifiers | `org.gikh.fixture.*`, `org.gikh.spike.*` | `xcodebuild` | only matter when apps are launched (GUI checks); identical across workspaces |

Not found: ports, `defaults` writes, writes under `$HOME` by any script or test, fixed temporary
names, `~/Library/Developer/Xcode/DerivedData` use.

## 3. Stress experiment

### Round r1: three copies at once, clean (2026-11-30 06:26–07:24Z)

Copies `c1`–`c3` at `f0fd0b8`, each: `swift build --build-tests -Xswiftc -warnings-as-errors`, then
`swift test --skip-build --skip '\.W08_'`, then the 76 non-GUI checks. Ten to fourteen agent lanes
were building at the same time (load average up to ~270 by the orchestrator's reading at 06:48Z).

| Copy | Build | Tests | Checks |
|---|---|---|---|
| c1 | exit 0, 133 s | 570 passed | 68 passed, 8 failed (55 min) |
| c2 | exit 0, 132 s | 570 passed | 68 passed, 8 failed |
| c3 | exit 0, 131 s | 570 passed | 68 passed, 8 failed |

The 8 failures are identical in all three copies and all are expected, none involves concurrency:
W00.3 (`cannot list commits since the pinned base 18fae58c3`: a copy has no history), W00.6,
W01.tag, W02.tag, W03.tag (no tags in a copy), W00.7 (full `swift test` includes the 95 W08_ tests
that crash on skeletons), W07.5 (known selection gap), and W00.4 (`invalid status 'closed'` in
task 0016, `invalid kind 'investigation'` in 0112, `invalid kind 'test-gap'` in 0113: **a real
failure at head, not a parallel effect**: the task validator does not accept these values). W07.8,
W07.2, W04.4 and W04.10, the checks that fail on any `warning:` line in a build log, passed in all
three copies. No `warning:`, `No space left`, `skipping cache` or `Another instance` line appears in
any of the round's logs.


### Configurations run one at a time afterwards (16:32–17:40Z)

The machine was not quiet: other agents kept the load average at 230–480 (10 cores) throughout, so
no measurement below is a true "alone" baseline. Every configuration is a clean build (all
`.build` directories removed, nested ones included).

| Config | What | Wall time (measured) | Result | Mean load | Min free disk |
|---|---|---|---|---|---|
| n1 | 1 copy: build, tests, 76 checks | build 133 s, tests 14 s, checks 47 min | 570 pass; 68/76, the same 8 expected failures | 250 | 10 GB (others' use) |
| bt1 | 1 copy: build + tests | 144 s + 8 s | 570 pass, 0 warning/error lines | 233 | 23 GB |
| bt2 | 2 copies at once | 191–218 s + ~18 s | 2 × 570 pass, 0 lines | 367 | 18 GB |
| bt4 | 4 copies at once | 179–182 s + ~13 s | 4 × 570 pass, 0 lines | 445 | 16 GB |
| bt6 | 6 copies at once | 255–270 s + ~14 s | 6 × 570 pass, 0 lines | 480 | 14 GB |
| resolve | 6 fresh packages resolving Yams, swift-syntax, argument-parser through the shared SwiftPM repository cache at once, 3 rounds | seconds | 18/18 exit 0, 0 warning/error/"skipping cache" lines | — | — |

Failure rate: **0 unexplained failures in 3 + 1 full check runs and 13 build/test runs**, with 2 to 6
of my copies plus 9–14 agent lanes building at once. Throughput scales well: 6 clean builds at once
take 1.8× the wall time of one (measured), i.e. about 3× the throughput.

Not done (out of time/usage budget, and the orchestrator asked for no new heavy experiments): the
incremental (non-clean) rounds beyond what r1/n1's checks themselves do (each full check run
rebuilds the root several times with different flags, so incremental builds were exercised inside
the checks), the full check run at N=2, 4, 6, and a focused W07.8 ×N run with `GIKH_W078_LOGS`.

## 4. Other findings on the way

- **Checks build fixtures in place, inside the workspace, and leave the output:** after one full
  run a copy holds `Spikes/{names,plugin-error,plugin-hello,xcode-error}/.build` = 1.85 GB (measured)
  besides the root `.build`; during W04 checks `Tests/Fixtures/W04/builds/{hello-app,error-app,hello-package}/.build`
  add ~1.8 GB more (seen mid-run). Per workspace, so not a parallel hazard, but a disk one.
- **Several checks rebuild the root with different flags** (`swift build --product gikh` without
  `-warnings-as-errors` in W01.5, W04.4, W04.7, W04.10; with it in W05.5, W05.10; `swift test --filter
  … -warnings-as-errors` in W04.10, W05.x, W06.1). In one workspace this alternates the build
  configuration; a check run and an agent's own build **in the same workspace** at the same time
  would contend for one `.build` (SwiftPM serialises them: "Another instance of SwiftPM …").
- **Checks that fail on any `warning:` line in a successful build log** (and so are the ones a
  non-compiler warning from SwiftPM/SwiftBuild/linker would break): W07.8 (three builds), W07.2
  (`client.log`), W04.4 (all but "no rule to process file '.gikh'"), W04.10 (filtered). F1 was one.
- **Temp leaks:** `$TMPDIR` holds 46,397 entries / 2.9 GB: 43,392 empty `TemporaryDirectory.*` (SwiftPM
  manifest compiles), ~1,000 empty SwiftPM lock files keyed by mktemp paths (unique, harmless), and
  450 `gikh-w06*` directories, 430 MB, left by the W06 tests (`W06Support.temporaryDirectory` is never
  removed; ~1 MB per `swift test`).
- **W00.4 fails at head** (not a parallel effect): the task validator rejects `status = "closed"`
  (0016), `kind = "investigation"` (0112), `kind = "test-gap"` (0113).

## 5. Conclusions

**Cause of the earlier failures.**
- F5 and F6 (and the other 05:48–05:58Z failures): **the full disk** (measured: "No space left" in
  the outputs; F5's rerun passed).
- F2, F3: same-checkout sharing before workspaces (D-0013); gone since D-0024.
- F4: colour codes (task 0111), deterministic.
- F1 (the original "spurious warning-as-error", 02:05Z): **not determined.** Its log is lost. What
  is established: the build succeeded, so the `warning:` line was not a Swift compiler diagnostic; it
  came from the build system, SwiftPM or a tool it ran. No "No space left" appears anywhere in the
  transcripts before 05:48Z, so the disk is not shown to be the cause (free space at 02:05Z is
  unknown). The two shared-state candidates on its path, the SwiftPM repository cache and the
  implicit module cache, did not produce a single warning in 6-way concurrent resolution or in any
  of the 13 concurrent builds and 4 full check runs above. Most likely (inferred): a transient
  build-system or disk-pressure warning; it has not recurred in any run since.

**Is anything other than CPU blocking truly parallel lanes?** Measured: no correctness problem.
Every workspace's build output, module caches (`.build/out/ModuleCache.noindex`,
`SDKExplicitPrecompiledModules`), index store and Xcode DerivedData (`-derivedDataPath` inside the
fixture) are per workspace; every temporary path is `mktemp`/UUID; no ports, `defaults` or `$HOME`
writes; no timeouts in tests or non-GUI checks. The shared user-level state (SwiftPM repository and
manifest caches, the clang implicit module cache in `/var/folders/…/C/clang/ModuleCache` used by
plain `xcrun swiftc`) is lock-protected and behaved under 6-way concurrency. **Parallel lanes are
safe** as long as (a) each lane has its own workspace and never runs two builds in one workspace at
once, and (b) the disk does not fill.

**Cause of the slowdowns (as far as established).**
- CPU oversubscription: measured. Load 230–480 on 10 cores (8 performance + 2 efficiency), each
  `swift build` spawns up to ~10 `swift-frontend` processes; a full check run took 47–55 min under
  load vs ~13 min reported quiet; a clean build 133–270 s depending on the number of builds.
- Shared SwiftPM caches/locks: measured not to be a bottleneck (resolution from cache under 1 s each
  even 6-way).
- Disk I/O: inferred contributor (every check copies the tree and resolves/builds fresh packages:
  ~2–4 GB written per full check run); not measured separately.
- Index store: per workspace (`.build/out`), no cross-lane contention found. The user's editor (VS
  Code "Code Helper" at ~87 % CPU at 17:13Z) watching the tree including `.worktrees/`: observed
  using CPU, inferred to add I/O load as lanes create and delete gigabytes there; not measured.

**Recommended caps (inferred from the measurements).** At most **4 heavy builds** (clean or full
check runs) at once on this 10-core machine: 4 clean builds finished in 1.25× the time of one, 6 in
1.8×, so beyond 4 each extra build mostly lengthens everyone's wall time; and at most **6 lanes**
that build, with full check runs **no more than 2 at a time** (each is an hour of heavy work under
load and writes several GB).

**Disk budget per lane (measured, this machine, f0fd0b8).**
| Item | Where | Size |
|---|---|---|
| `swift build --build-tests` (clean) | `<workspace>/.build` | 0.94 GB |
| `swift test` run | `$TMPDIR/gikh-w06*` (leaked) | ~1 MB, never removed |
| full non-GUI check run, left behind | `Spikes/*/.build` in the workspace | 1.85 GB |
| full check run, transient | W04 fixture `.build`s in the tree (~1.8 GB) + `mktemp` copies in `$TMPDIR` | ~2–4 GB peak (inferred from df; others were writing) |
| one fixture app `xcodebuild` | `<fixture>/.build/DerivedData` | 0.54–0.70 GB (error-app 541 MB, hello-app 698 MB, xcode-error 640 MB) |
So: about **1 GB per building lane, 3 GB per lane that has run the checks, plus ~4 GB headroom
per concurrent check run**. Keep free space ≥ 4 GB × concurrent check runs + 5 GB; delete
`Spikes/*/.build` and `Tests/Fixtures/**/.build` after check runs.

**Timeouts under load.** Tests and non-GUI checks: none (measured by grep: no `sleep`, `timeout`,
`timeLimit` or deadlines; `waitUntilExit` without limit). Only `scripts/launch-app.sh` (GUI) has
fixed waits: 15 s for the launched app's process to appear (60 × 0.25 s), the requested run time
(e.g. 10 s) after which the app must still be alive, 15 tries to find a window (each a `swift`
script run, so it scales with load), and 5 s for the app to stop before KILL (harmless). Under load
300+ the 15 s process-appearance window is the one that can trip (inferred; not observed). Advice:
run GUI checks with no heavy build running, or raise that window to 60 s through a lock change.

## Files

Logs and samples: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0112/logs/{r1,n1,bt1,bt2,bt4,bt6}/`
(per copy: `summary.txt`, `build.log`, `test.log`, `checks.log`, `check-logs/`; per config:
`samples.txt` with load, free disk and builder counts every 15 s). Harness: `run.sh`, `cfg.sh`,
`series.sh`, `resolve.sh` in the same directory. All built copies have been deleted (scratch is 8 MB).
No lock change is proposed: nothing found requires a script change for parallel safety.

VERDICT: DONE
