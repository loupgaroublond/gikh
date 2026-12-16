# The release phase: fixes after the review

The independent review (`evidence/WR/review.md`, verdict APPROVE WITH CHANGES) asked for changes
before the release work can merge. This lane makes them. Each item below says what changed, which
run proves it, what is not done, and what the user must decide. Paths use `~` for the home directory.

Status: in progress.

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

## 5. Docs

Not started.

## 6. docs/release.md

Not started.
