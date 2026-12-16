# WR.7: proposed lock change, a narrow copyright-holder allowance in the privacy scan

Status: PROPOSED. Nothing under `scripts/` or `Tests/` is changed by the commits that carry this
directory. Apply with `git apply evidence/WR/wr7-proposed-lock-change/privacy-allowance.patch` once a
`DECISIONS.md` entry approves it (the patch already holds the new `Tests/tests.lock` entries).

## Why

`scripts/release/check.sh WR.7` fails with "local-release.sh failed". Cause, confirmed by running
it: `local-release.sh` scans the trimmed release tree with `privacy-scan.py`, which refuses the git
user's name; `LICENSE.md` (the owner's own license text, kept on purpose) names the owner on line 17
(`Copyright (c) 2026 <name>`) and line 38 (`1.5. "Copyright Holder" means <name> and any successors
or assigns.`). Log: `baseline-unpatched.log`.

## The allowance

In the file `LICENSE.md` directly under `--root`, the git user's FULL name is accepted on a line that
is exactly one of two shapes: `Copyright [(c) or ©] <year or year-range> <name>` and
`<n.n>. "Copyright Holder" means <name> and any successors or assigns.`. Everything else is as before.

Decisions on the cases the task left open:

| case | result | why |
|---|---|---|
| name on the copyright line or the holder definition of the root `LICENSE.md` | allowed | the ruling |
| name on any other line of `LICENSE.md` (sentence, path, list item, extra words, a part of the name) | refused | the ruling covers the holder, not mentions; tying it to the two full-line shapes keeps a stray mention or a path out |
| the name in any other file, or in a file name | refused | unchanged |
| an email anywhere, also on a holder line or in `LICENSE.md` | refused | unchanged; a holder line with anything else on it is not a holder line |
| `LICENSE.md` in a subdirectory, `license.md`, `LICENSE`, `LICENSE.txt` | refused | the allowance is the exact relative path `LICENSE.md` |
| scan without `--root` | nothing allowed | the root is how the scan knows which file is the root one |
| no license in the tree | unchanged | |

All other rules (account name, home path, host name, UUIDs, temporary paths, any home-directory path) apply to
`LICENSE.md` as before.

## Hunks

`scripts/release/privacy-scan.py` (locked, modified):
1. header comment: states the allowance.
2. `git_user_name()`: the name lookup that `deny_list()` already did, now shared (same lookup order).
3. `LICENSE_FILE`, `NAME_KIND`, `HOLDER_LINES`, `holder_line()`: the two line shapes; the name is
   substituted by a NUL placeholder first, so the line must hold nothing else.
4. `scan_text(text, deny, holder=None)`: on a holder line the "git user's name" kind is dropped; no
   other kind is.
5. `main()`: passes the name only when `--root` is given and the file's path relative to it is exactly
   `LICENSE.md`.

`scripts/release/checks/WR.7.sh` (locked, modified, one line): the tarball unpacks to
`gikh-<version>/`; the scan root becomes that directory, so the release's `LICENSE.md` is the root one
(the scan of the tarball otherwise sees `gikh-<version>/LICENSE.md`, which case e refuses). Same files
scanned. `local-release.sh` already scans with the repository as root and is unchanged.

`Tests/tests.lock` (not a locked file itself): two entries replaced (`privacy-scan.py`, `WR.7.sh`),
one added (the self-test).

New file `scripts/release/privacy-scan-selftest.sh` (28 cases, a-f of the task plus rules left
unchanged). The made-up user `Zelda Quuxbert` is injected through `GIT_CONFIG_GLOBAL`, which is how
the scan reads the name; no new parameter. `PRIVACY_SCAN=<path>` runs the cases against another copy of
the scan (used to show them failing on the old one). Shapes the scan refuses (email, home path, UUID,
temporary path) are assembled at run time, because WR.5 scans `scripts/release/` too.

Locked files changed: `scripts/release/privacy-scan.py`, `scripts/release/checks/WR.7.sh`.
Files added: `scripts/release/privacy-scan-selftest.sh`. Manifest: `Tests/tests.lock`.

## Evidence (all in this directory; real name, email and home path redacted as `<name>`, `<email>`, `<home>`)

- `baseline-unpatched.log`: WR.7 fails at lines 17 and 38 of `LICENSE.md`; WR.5 passes.
- `selftest-unpatched-scan.log`: the self-test against the old scan (4 failures: the allowed cases; case 20 fails only because its file also holds the copyright line).
- `trial-patched.log`: scratch copy with the patch: WR.7, WR.5, WR.6 PASS, self-test 28 of 28, lock `--tree-only` verified.
- `violations.log`: three violations (and two variants) in a release tree made by `local-release.sh`: each refused with exit 1; the clean tree passes.
- `privacy-allowance.patch`: the patch.

Observation, not changed: a scan finding for a file NAME prints the file name, so a file named after
the holder would be printed in the log (the self-test exempts that case from its "output never names
the name" check).
