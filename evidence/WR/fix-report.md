# The release phase: fixes after the review

The independent review (`evidence/WR/review.md`, verdict APPROVE WITH CHANGES) asked for changes
before the release work can merge. This lane makes them. Each item below says what changed, which
run proves it, what is not done, and what the user must decide. Paths use `~` for the home directory.

Status: items 1 to 6 done. At the tip, WR.1, WR.2, WR.3, WR.5, WR.6 and WR.7 pass and `swift test`
fails exactly the 21 tests of `T0157_*`/`T0158_*` (red by design); WR.4 was not run (it installs
with Homebrew and refuses while the acceptance run's `gikh` is installed). All runs:
`evidence/WR/fix-run.log`.

## 1. Privacy of the collected evidence

**What changed.**
- New `scripts/release/privacy-scan.py`: scans files or trees and refuses any of the account name
  (`id -un`, also inside `-Users-<acct>-` encodings), the home path (and its real path), the git
  user's name, its parts and email, the host name, any email address outside an allow list
  (`example.invalid`, `example.com`, `example.org`, `anthropic.com`), UUIDs, per-user temporary
  paths (`/tmp/claude-<uid>`, `/var/folders/<x>/`), and any `/Users/<x>` or `/home/<x>` path. The
  deny list is computed at run time; nothing private is written in the script. A finding prints the
  file, the line and the kind, never the matched text.
- `collect-acceptance.sh` copies no transcript and no tmux log any more. It stages everything in a
  temporary directory, derives `facts.json` (see item 2), scans the staged files, and only when
  the scan is clean replaces `evidence/WR/acceptance/`. On a finding it exits 1 and leaves the
  repository unchanged. `repo-mentions.txt` is gone (its count is in `facts.json`).
- `latin-names.tsv` no longer counts `_` or text inside regex literals (review, point c, 4a/4b).
- WR.5 now runs the same scan over `docs/release.md`, `docs/install.md`, the spec, `release/`,
  `scripts/release/` and `evidence/WR/` (the old check caught only `/Users/<x>/`).
- `evidence/WR/proof-run.log` held seven `/var/folders/<x>/<y>/T/` paths (a per-user identifier);
  replaced by `$TMPDIR/`.

**Proof.**
- The scan over the committed `evidence/WR/acceptance/` (as left by the review: `tmux.log` and
  `transcript.jsonl` already removed) found nothing; the whole WR tree found only the
  `/var/folders` paths above.
- A planted file with the home path, the encoded account name, a personal email, a UUID, a
  `/private/tmp/claude-<uid>` path, a `/home/<x>` path, a `/var/folders` path and the git user's
  name: all eight lines flagged.
- WR.5 with a planted file holding the home path under `evidence/WR/`: FAIL; without it: PASS.
- The collector's run over the real run directory: "49 file(s) scanned, nothing private found"
  (`evidence/WR/fix-run.log`).

**Not done.** The commit `834666b0` (in this repository's history) still holds the old `tmux.log`;
only a separate release repository (item 3) keeps it from being published.

## 2. A stronger WR.6

**What changed.** The collector now writes, besides the sources:
- `facts.json`, derived from **every** session JSONL under the Claude projects directory of the
  run's working directory (5 here: the main session and four teammates), read and never copied:
  their count and sha256s; the tool calls by name; the `brew` commands taken from `Bash`
  `tool_use` inputs (not from text, so the install page itself no longer matches); counts of this
  repository's paths (this workspace, the main checkout, `~` forms) in tool inputs and anywhere in
  the transcripts, of `Examples/` anywhere, and of `checkouts/gikh/{Examples,evidence,Tests,tasks,DECISIONS.md}`
  in tool inputs and anywhere; and, read from Homebrew at collection time, `brew list --versions
  gikh`, whether the prefix is Homebrew's, the install receipt's tap and time (and whether it is
  after the run's start), whether the tap's formula downloads the run's own tarball, and the
  installed `gikh --version`.
- `rebuild.tsv`: each of the five programs rebuilt from the **collected** sources (the files that
  are committed) in a fresh directory: `xcodegen generate`, `xcodebuild build` with its own
  derived-data directory (so a fresh SwiftPM clone of the run's release), `** BUILD SUCCEEDED **`,
  the product, the number of plugin outputs, and the sha256 of the source tree.

WR.6 reads only committed files. It requires: the five projects with `.gikh` sources only and the
release URL; five successful rebuilds with the right product, at least as many plugin outputs as
`.gikh` files, and a source-tree sha256 equal to the one it computes over the committed
`projects/<program>/` (this ties products to sources); `brew install` in a tool input; `gikh
<version>` installed from `gikh-local/gikh` after the run's start, from the run's tarball; every
read count 0. `STATUS` is still required to be `DONE`, but it is no longer the evidence.

**Proof** (`evidence/WR/fix-run.log`). The collector against `~/gikh-acceptance-20261215-191922/`
(the run left in place, `gikh` still installed from the tap; nothing installed, uninstalled or
started): five rebuilds succeeded in 47 to 63 s each, with 10 to 12 plugin outputs; 5 transcripts;
the brew commands were `brew tap gikh-local/gikh <run>/release/homebrew-gikh` and `brew install
gikh-local/gikh/gikh`; the receipt is from 03:24:15Z, five minutes after the start; every read
count is 0 (the only `checkouts/gikh/` text in the transcripts is two `checkouts/gikh/Sources`
compiler lines). WR.5 and WR.6 PASS. With a read count set to 3 by hand, WR.6 FAILs.

**Not done.** The run was on a warm machine (review F11); that is unchanged.

## 3. The release ships only the tool

**What changed.** `local-release.sh` no longer tags `jj file list`. It builds a separate release
repository from an allow-list of tracked files: `Package.swift`, `Package.resolved`, `Sources/`
(`CIndexStore`, `GikhCore`, `gikh`, the wrapper modules and the umbrella), `Plugins/`, and a
`LICENSE` if one is ever added; it rewrites `Package.swift` without the `GikhCoreTests` test
target (refusing if anything still names tests, examples or spikes), writes a short `README.md`,
and renders `docs/install.md` with the public values (`GIKH_PACKAGE_URL`, `GIKH_TAP`,
`GIKH_TAP_URL`; `example.invalid` placeholders by default, so no local path enters the tree). The
lexicon is compiled into `GikhCore` and the plugin reads nothing from the package tree, so
`lexicon/` and `bibliotek/` are not needed. The release commit names its source commit. Before
tagging, the tree is scanned with `privacy-scan.py`. The result: **109 files, a 382 KB tarball**
(the acceptance run's release: 2890 files, 9.9 MB).

**sha256 (review F9).** With `GIKH_TARBALL_URL` set, the script downloads that URL with `curl` and
hashes the download; it refuses if the download fails. `GIKH_TARBALL_SHA256` gives the value
directly (for a release asset). Proof: with `GIKH_TARBALL_URL=file://<a different file>` the
formula got that file's sha256, not the local archive's; with a missing file the script stopped.

**WR.7** (new): makes a local release and checks that the tag and the tarball hold the same files;
that every file is in the allow-list and none is under `Examples`, `Tests`, `Spikes`, `evidence`,
`tasks`, `scripts`, `tools`, `bibliotek`, `lexicon`, `release`, `.claude`, `.vscode` or is one of
the decision log, questions, progress, `CLAUDE.md`, the handover, the design document or the
lexicon review; that `Package.swift` names no test target; that the commit names its source
commit; that the formula's sha256 is the tarball's; and `privacy-scan.py` over the unpacked
tarball. It prints a NOTE, not a failure, when there is no LICENSE. PASS; with `DECISIONS.md` and
`Examples/` added to the allow-list by hand (reverted), FAIL with 100 problems.

**Proof that the trimmed release builds** (`scripts/release/release-build-proof.sh`, new;
`evidence/WR/fix-run.log`): on the unpacked trimmed tarball, the formula's `install` steps
(`swift build --disable-sandbox -c release --product gikh` with `CC`/`CXX` unset) built `gikh`;
it printed `gikh 0.1.0` and passed the formula's `test` steps (to Yiddish and back, byte for byte);
then the SwiftPM proof and the XcodeGen proof both built against the trimmed `gikh.git` by
`file://` URL (`swift run hello` gave the expected output; `BUILD SUCCEEDED`). 5 min 33 s.
Nothing was installed: WR.4 (brew install from a local tap) was **not** run, because the
acceptance run's `gikh` is still installed and WR.4 refuses then. Run WR.4 after
`collect-acceptance.sh --cleanup`.

**Not done.** The umbrella product `ביבליאָטעק` is still in the release (not this lane: C3).

## 4. LICENSE

There is none, and this lane did not choose one. WR.7 reports its absence as a NOTE.
`local-release.sh` copies a `LICENSE` (or `LICENSE.<ext>`) if one is added, and the release README
then says "See LICENSE"; today it says "No license has been chosen yet". The formula has no
`license` stanza either. **The user must choose a license before anything is published.**

## 5. Docs, the version-skew warning, `gikh compile`

**`evidence/WR/report.md`**: a new §0, "Corrections after the review": WR.5 failed at the tip
after the evidence commit; the committed `tmux.log` had been edited by hand; WR.6 could have
passed a bad run; `gikh compile` from Homebrew is broken, not untested; the release is trimmed now;
C1 and C9 changed. The stale lines point to §0.

**`docs/install.md`** (what the review found a stranger is not told):
- §2: start from an empty directory; keep the English sources outside the build's source
  directories; the output directory per layout (`Sources/hello/` for SwiftPM, `Sources/` for
  XcodeGen; review F10.1); what `--project` really does (reads the project dictionary, adds
  entries only when needed, cannot give new words; F10.2); `--module` is required with it.
- §3 and §4: every setting and flag with its reason (`sources: ["."]`, `plugins:`, `platforms:`,
  `sources`/`buildPhase`, `EXCLUDED_SOURCE_FILE_NAMES`, `buildToolPlugins`,
  `ENABLE_USER_SCRIPT_SANDBOXING`, the ad-hoc signing settings, `GENERATE_INFOPLIST_FILE`,
  `SWIFT_VERSION`, `-skipPackagePluginValidation` and the trust prompt in the Xcode window
  (F10.5; described from Xcode's behaviour, not tried here: no GUI), `-derivedDataPath`).
- §5: a column with what each module brings, and what to do about `unable to resolve module
  dependency: '_<name>'` (F10.3). Taken from `Package.swift`'s target dependencies.
- §6: measured first-build times (F10.7); the English-name workaround now says it does not
  survive a reconversion; `gikh compile` from Homebrew does not work for programs importing a
  wrapper module (F6).
- New §7 "Known limits": `main` of a custom entry point, `CodingKeys`, ArgumentParser option names
  (with `customLong`/`customShort`, which must stay English too), SwiftData `@Model` names; the
  wrapper gaps and the English-name workaround; that a `to-english`/`to-yiddish` round trip undoes
  it; own names must be lexicon words.
- Requirements: Xcode 27.2 or later, tested with 27.3; the formula now says 27.2 as well (it said
  27.0; F10.6).

**The version-skew warning** (review F7; the user's warn-only rule). A cheap, honest place exists:
`gikh to-yiddish`, `to-english` and `to-hybrid` with `--project <dir>` read `Package.resolved` in
`<dir>` and in its `.xcodeproj`/`.xcworkspace`, and when the pin of the package `gikh` differs from
`GikhCore.version` print one `gikh: warning: … pins the Gikh package X, but this gikh is Y; …`
line. Warn only; the exit status does not change (`Sources/gikh/TranspileCommands.swift`).
Tried in a scratch project: a pin of 0.0.9 warned, a pin of 0.1.0 did not. Not covered (open):
`gikh fmt`, `verify` and the rest (no project directory), and projects never resolved.

**`gikh compile`'s hint** (F6). Its note still names `swift build --product ביבליאָטעק`: the locked
check W04.11 (B2, C1) requires exactly that text, so changing it needs the lock process (with C3,
the umbrella's removal). Instead, when the running `gikh` is not inside a package's `.build/`
(as with Homebrew), a second note says that `gikh compile` has no wrapper library there and
to build with SwiftPM or Xcode and GikhPlugin (`Sources/gikh/BuildCommands.swift`). Tried with a
copy of `gikh` outside `.build/`: both notes print. W04.11's greps still match (an extra line).

`swift test` after these changes: 1154 tests, 21 fail, all in `T0157_*`/`T0158_*`.

## 6. docs/release.md

Updated for all of the above: the release repository (new §1.5), the formula's sha256, versions
and the warning (§1.4), the user project and writing loop (§2), the install page (§3), the
derived evidence and privacy (§4, §4.1), the checks table with WR.5 to WR.7 and
`release-build-proof.sh` (§5), the choices (§6: C1 and C9 revised; new C10 to C15), and the
local-versus-real table (§7).

## Files to lock (through the lock process)

All new or changed files under `scripts/release/` show as "file is not locked" in
`python3 -I scripts/testlock.py verify` and nothing else does: `acceptance.sh`, `check.sh`,
`checks/WR.1.sh` to `WR.7.sh`, `collect-acceptance.sh`, `local-release.sh`, `privacy-scan.py`,
`proof-build.sh`, `release-build-proof.sh`, `render-install.sh` (15). Also, as the review asks,
the fixtures `evidence/WR/proof/` (they live outside the locked trees). As the review noted, the
checks were written by the lane that wrote the code; this lane also wrote WR.7 and rewrote WR.6.

## What is not done

- WR.4 was not run (needs `collect-acceptance.sh <run> --cleanup` first, then
  `scripts/release/check.sh WR.4`); it would now install the trimmed release.
- Not this lane: the transpiler defects (silent `main`, `CodingKeys`, option names, the `@Model`
  crash, wrapper gaps), the umbrella's removal, GUI screenshots, publishing, recording C1 to C15
  in `DECISIONS.md`, locking, the rebase onto `beaa1731`.
- `gikh compile` and the internal subcommands are still in the public help (F6, C15).
- The commit `834666b0` in this repository's history still holds the old `tmux.log`. The release
  repository keeps it from being published; this repository's history must not be published.

## Decisions for the user

1. **A LICENSE** (C13): none exists; nothing can be published without one. The formula then
   gets a `license` stanza.
2. **The release repository** (C11): where it is hosted and under which name; its history holds
   only release commits generated by `local-release.sh`.
3. Whether the version-skew warning's place (C10) is enough, or `fmt`/`verify` should look for a
   project too.
4. The Xcode requirement (C14): 27.2 is stated; only 27.3 has been tested.
