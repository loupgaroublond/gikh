# WR, the release phase: lane report

Task 0192; design in `docs/release.md`. Written by the WR lane (claude-opus-5-5), 2026-12-15.
Nothing was published. Everything below was proven on this machine.

## 0. Corrections after the review (2026-12-15)

The independent review (`evidence/WR/review.md`) found statements here that were or became false.
What is true now (the fix lane's report: `evidence/WR/fix-report.md`):

- **"WR.1 to WR.5 pass" stopped being true** when the acceptance evidence was committed
  (`834666b0`): WR.5 failed on the committed `tmux.log`, which held garbled forms of the account
  name. That file had also been edited by hand after collection (the exact account name replaced),
  which its commit did not say. `tmux.log` and `transcript.jsonl` are now removed; the collector
  commits no raw transcript, derives `facts.json` instead, and refuses private data. At the fix
  lane's tip WR.5, WR.6 and WR.7 pass (`evidence/WR/fix-run.log`); WR.1 to WR.3 were not re-run
  there, and WR.4 was not run (the acceptance run's `gikh` is still installed).
- **WR.6 could have passed a run that cheated or failed** (review F5). It now requires a clean
  rebuild of the five programs from the committed sources, Homebrew facts read at collection time,
  and zero reads of this repository or of the package checkout's `Examples/` and other internal
  directories across all five session transcripts.
- **§3 item 5: `gikh compile` from Homebrew is broken, not untested**: any program importing a
  wrapper module fails with `no such module`. `docs/install.md` §6 now says so, and `gikh compile`
  prints a second note saying what works instead.
- **§5: the released tree is no longer every tracked file.** `local-release.sh` makes a separate
  release repository of 109 files (the package, plugin and wrapper library); see the fix report.
- **C1 "no version check exists anywhere"**: `gikh to-yiddish`/`to-english`/`to-hybrid` with
  `--project` now warn when the project pins another package version.
- **C9**: the repository-read count now covers every session transcript and the package
  checkout's `Examples/`, `evidence/`, `Tests/`, `tasks/` and `DECISIONS.md`.

## 1. What is done and what proves it

| Deliverable | Files | Proven by |
|---|---|---|
| The design of the phase, with exit checks WR.1 to WR.6 and the choices | `docs/release.md` | (a document) |
| A library product per wrapper module (12), next to the plugin and `gikh`; the plugin writes the implicit-imports file when a target depends on any wrapper product, not only on the umbrella; `GikhCore.version` is `0.1.0` | `Package.swift`, `Plugins/GikhPlugin/GikhPlugin.swift`, `Sources/GikhCore/GikhCore.swift` | WR.1; WR.2 (asserts the implicit-imports file for a target that depends only on `״יסוד`) |
| The Homebrew formula and a local release (tagged package repository, tarball, tap) | `release/homebrew/gikh.rb.in`, `scripts/release/local-release.sh` | WR.4: `brew install` from the local tap, `gikh --version` prints `gikh 0.1.0`, `to-yiddish` then `to-english` of a file in a temporary directory gives it back byte for byte, `brew test` passes, then uninstall and untap |
| A SwiftPM project outside the repository, in `.gikh`, by path | `evidence/WR/proof/swiftpm/` | WR.2: `swift build`, `swift run hello` prints `expected-output.txt` |
| An XcodeGen app outside the repository, in `.gikh`, by path | `evidence/WR/proof/xcode/` | WR.3: `xcodegen generate`, `xcodebuild build`, the `.app` exists (not launched) |
| Both proofs against the **released** package, by its `file://` git URL and `from: "0.1.0"` | (the same) | WR.4, second half |
| Public install instructions, with four tokens filled per release | `docs/install.md`, `scripts/release/render-install.sh` | WR.4 renders it; WR.5 checks it names exactly the 12 wrapper products and no token is left |
| The product spec of the five programs | `docs/release-acceptance-spec.md` | WR.5: no Hebrew-script character, no example source file name, no `Examples/`, no home path |
| The acceptance launcher and collector | `scripts/release/acceptance.sh`, `scripts/release/collect-acceptance.sh` | not run (the orchestrator starts the run); the collector was tried on a made-up run directory |
| The checks and their runner | `scripts/release/check.sh`, `scripts/release/checks/WR.1.sh` … `WR.6.sh`, `scripts/release/proof-build.sh` | `evidence/WR/proof-run.log`: WR.1–WR.5 PASS in one run at `4446555c` (WR.5 later failed: §0) |

WR.6 fails until the acceptance run is collected (it says so).

Because `Sources/` changed (the version string), the full suite ran once at the end in this
workspace: `swift test`, 1154 tests in 166 suites, 21 tests failing, all in the suites
`T0157_*` and `T0158_*` (red by design). `python3 -I scripts/testlock.py verify` reports exactly
12 problems, each "file is not locked" for one of the new files listed in §7.

## 2. How to start the acceptance run (the orchestrator)

```sh
cd <the wr workspace or any checkout of this tree>
scripts/release/acceptance.sh                 # or: scripts/release/acceptance.sh <run-dir outside the repo>
```

It refuses to start if a `gikh` formula is installed, if the tap `gikh-local/gikh` exists, or if a
tmux session `gikh-acceptance` exists. It makes `~/gikh-acceptance-<timestamp>/` with `release/`
(the local release) and `work/` (only `SPEC.md` and `INSTALL.md`), starts
`claude --safe-mode --permission-mode auto --session-id <uuid> --name gikh-acceptance "<prompt>"`
in the detached tmux session `gikh-acceptance` in `work/`, and logs the pane to `tmux.log`.
`GIKH_ACCEPTANCE_CLAUDE_FLAGS` replaces the flags; `GIKH_ACCEPTANCE_MODEL` adds `--model`.

- **Watch:** `tmux attach -t gikh-acceptance` (detach with `C-b d`).
- **Finished:** `<run-dir>/work/STATUS` exists (first line `DONE` or `BLOCKED: …`), or the pane
  shows `[claude exited]`. A permission prompt in auto mode stops the session until answered.
- **Then:** `scripts/release/collect-acceptance.sh <run-dir>` (writes `evidence/WR/acceptance/`,
  home paths replaced by `~`), `scripts/release/check.sh WR.6`, screenshots of the four GUI apps
  by the orchestrator, and `scripts/release/collect-acceptance.sh <run-dir> --cleanup` (kills the
  tmux session, uninstalls `gikh`, untaps). The run directory is left for the orchestrator to delete.

## 3. What is not done, and risks for the acceptance run

1. **The wrapper library covers only what the five example apps use, and `to-yiddish` does not
   know that.** It translates a member name with a lexicon word even where ביבליאָטעק has no
   wrapper; the build then fails. Seen while writing the proof: `Dictionary.keys` (`שליסלען`: "has
   no member"), `String.contains("…")` (the Yiddish name resolves to the `Character` overload), and
   `Date(timeIntervalSince1970:)` (no such label). The workaround, which works and is in
   `docs/install.md` §6: write that one name in English in the `.gikh` file, `gikh fmt`, build.
   A fresh session writing the five programs its own way will meet this often. **This is the
   biggest risk of the run**, and a real defect: `to-yiddish` should keep a name English when the
   wrapper does not exist, or the wrapper should exist. Not fixed in this lane (it is transpiler
   work, outside the phase's packaging scope).
2. **A project cannot give its own names new Yiddish words.** The project dictionary
   (`לעקסיקאן.yaml`) accepts only words already in the canonical or suggested lexicon
   (docs/a-to-b.md §5.3), and the lexicon is compiled into `gikh`. A stranger's `CounterView` stays
   `Counter־בליק` unless they rename it to lexicon words. `docs/install.md` tells them to choose
   names made of common words. The spec asks for as few English names as possible; WR.6 reports the
   count (`latin-names.tsv`) and does not assert it (choice C8).
3. **The umbrella product `ביבליאָטעק` is still there** (D-0147 removes it). Removing it needs
   changes to locked check W07.2, the locked T0155 fixtures, three Spikes, `gikh compile` and the
   five example `project.yml`s, so it was not small. It is not in the public documents. Proposed: a
   task that moves the example apps to per-module products and changes the locked checks through
   the lock process.
4. **SwiftPM needs `sources: ["."]`** in a target whose only sources are `.gikh` files; without it,
   SwiftPM builds nothing and only warns. Documented; not changeable from the plugin.
5. **`gikh compile` from Homebrew** looks for ביבליאָטעק next to the tool, where a Homebrew install
   has none. (Corrected in §0: it is broken for any program that imports a wrapper module.)
6. **Disk:** the machine had about 14 GB free. Each project's first build compiles `gikh` and
   swift-syntax: about 0.5 GB for the SwiftPM proof; five Xcode projects in the acceptance run will
   need a few GB, plus the Homebrew build (removed after install).
7. **First build time:** the formula builds in about 4 minutes; a project's first build about a
   minute here (warm SwiftPM cache).
8. Not run: the acceptance session, GUI launches, screenshots (none in this lane).

## 4. The choices (for DECISIONS.md; the orchestrator records them)

C1 the plugin runs the package's own `gikh`, built from source, never a `gikh` on `PATH`, so no
version check exists anywhere (D-0150 item 2 in its strongest form); C2 no binary target yet; C3 the
umbrella stays, undocumented, until a task removes it; C4 the formula builds from source with no
Homebrew dependencies, and it removes Homebrew's compiler shims from `PATH` because they add an SDK
path that breaks swift-syntax's C target (found in the first install attempt); C5 the first version
is 0.1.0, one number for tag, formula and `gikh --version`; C6 `docs/install.md` carries four tokens
filled at render time; C7 the WR checks live in `scripts/release/checks/`, outside
`scripts/check.sh`, because WR.4 installs software and WR.6 needs a finished run; C8 the
acceptance run asserts building from `.gikh` sources with the released toolchain, and reports
English names left; C9 the session is told not to read this repository, and WR.6 counts the
repository's path in its transcript. Reasons: `docs/release.md` §6.

## 5. The local proof against the real release

Every difference is a value given to a script, not an edit of a document:

| Place | Local proof | Real release |
|---|---|---|
| package URL (`docs/install.md`, user projects) | `file://<dir>/gikh.git`, a one-commit git repository of `jj file list`, tagged `0.1.0` | the public git URL of this repository, tag `0.1.0` |
| formula `url` and `sha256` | `file://<dir>/gikh-0.1.0.tar.gz` | the tag's tarball; `GIKH_TARBALL_URL=… scripts/release/local-release.sh <dir>` fills it and its checksum must be of the downloaded file |
| formula `homepage` | `https://example.invalid/gikh` | `GIKH_HOMEPAGE=…` |
| tap | `brew tap gikh-local/gikh <dir>/homebrew-gikh` (WR.4 uses `gikh-wrcheck/gikh`) | `brew tap <owner>/gikh` from a public `homebrew-gikh` repository |
| install instructions | `render-install.sh` with the local `release.env` | the same script with a `release.env` of the public values |

The released tree was every tracked file, `evidence/` included (about 36 MB). Superseded (§0): the
release is now a separate trimmed repository.

## 6. What the user decides and does to publish

1. Where the repository is published (host, owner, name), and that `attempt-003` (or what follows
   it) becomes the published history.
2. Tag `0.1.0` there (SwiftPM needs the tag).
3. Create the tap repository `homebrew-gikh` holding `Formula/gikh.rb` rendered from
   `release/homebrew/gikh.rb.in` with the tag's tarball URL, its SHA-256 and the homepage.
4. Render `docs/install.md` with the public values (`render-install.sh`) and publish it (for
   example as the repository's install page).
5. Optional later: bottles for the formula; a binary artifact bundle for the plugin (C2).

## 7. Files to lock

New files under `scripts/` (none existing was changed; `testlock.py verify` shows them as "not
locked"): `scripts/release/acceptance.sh`, `scripts/release/check.sh`,
`scripts/release/collect-acceptance.sh`, `scripts/release/local-release.sh`,
`scripts/release/proof-build.sh`, `scripts/release/render-install.sh`,
`scripts/release/checks/WR.1.sh` … `WR.6.sh`.
