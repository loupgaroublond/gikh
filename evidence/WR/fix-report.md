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

Not started.

## 4. LICENSE

Not started.

## 5. Docs

Not started.

## 6. docs/release.md

Not started.
