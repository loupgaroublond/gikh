# WR.7 report: the privacy scan and the license

Cause (confirmed by running `scripts/release/check.sh WR.7` and `local-release.sh`): the release
privacy scan refuses the git user's name; `LICENSE.md` names the owner on line 17 (copyright line)
and line 38 (the "Copyright Holder" definition). Nothing else in the release tree is flagged.

Proposed (not applied): `evidence/WR/wr7-proposed-lock-change/privacy-allowance.patch`, explained hitems
by item in the README beside it. The allowance: the git user's full name is accepted only on the two
holder lines of the root `LICENSE.md` (found as `--root`-relative path `LICENSE.md`); everything
else, emails included, is refused as before.

| trial (scratch copy of the tree with the patch applied; `git apply --check` also passes on this workspace) | result |
|---|---|
| self-test `scripts/release/privacy-scan-selftest.sh`, 28 cases | 28 of 28; on the old scan 4 fail (the allowed cases), as intended |
| `check.sh WR.7` | PASS (before: FAIL) |
| `check.sh WR.5` | PASS (it scans `scripts/release/`, so the self-test builds its refused shapes at run time) |
| `check.sh WR.6` | PASS (reads committed files only) |
| name in README.md | refused |
| email in LICENSE.md (git email, and an unrelated one) | refused |
| home path in a log | refused |
| name on a sentence line of LICENSE.md | refused |
| `testlock verify --tree-only` with the patch's manifest | 1396 files verified |

Not run: WR.1-WR.4 (WR.4 uses Homebrew; WR.7's own flow only builds a git repository named
`homebrew-gikh` under a temporary directory and never calls `brew`). The scratch tree was a jj copy
under the job's scratch directory, deleted at the end.

Redaction: every committed file here was grepped for the git user's name and email and for the home
path prefix before committing; hits were replaced by `<name>`, `<email>`, `<home>` in the logs (the
check found none left).

Needs a decision:
1. Approve the lock change (DECISIONS.md entry, then apply the patch; the manifest is in it).
2. Whether WR.5 should also run the self-test (not proposed: one more locked change).
3. The scan prints file names of findings; a file named after the holder would print it.
