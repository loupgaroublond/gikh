# Publishing Gikh 0.1.0: the runbook

Nothing here has been run. Every step that leaves this machine is marked **PUSH** and waits for the
user's go (D-0150, D-0191). The values in `<…>` are the user's to choose.

| Value | Meaning | Example form |
|---|---|---|
| `<OWNER>` | the account or organization on the git host | |
| `<REPO>` | the public release repository (NOT this development repository) | `gikh` |
| `<TAP>` | the Homebrew tap; its repository must be named `homebrew-<something>` | `<OWNER>/gikh` → repository `homebrew-gikh` |
| `<VERSION>` | `GikhCore.version`; the tag | `0.1.0` (what the tree says now) |

## 0. Before the go

- The tree to release is the tip of `attempt-003`. On it: `scripts/check.sh --only W00.7` (the whole
  test run) and `python3 -I scripts/testlock.py verify` pass; `scripts/release/check.sh WR.1` …
  `WR.7` — WR.6 fails on a product's name only (D-0192, task 0240).
- Read `docs/known-issues.md` once; it becomes the release notes.
- Decide whether `attempt-003` is merged to `main` first (the handover forbids pushing to `main`
  without the user).

## 1. Create the two empty public repositories (the user, on the host)

- `<OWNER>/<REPO>`: empty, no README, no license file (the release brings its own).
- `<OWNER>/homebrew-gikh`: empty.

## 2. Build the release tree and push it — **PUSH**

```sh
cd <this repository>
export GIKH_PACKAGE_URL=https://github.com/<OWNER>/<REPO>.git
export GIKH_TAP=<OWNER>/gikh
export GIKH_TAP_URL=https://github.com/<OWNER>/homebrew-gikh.git
export GIKH_HOMEPAGE=https://github.com/<OWNER>/<REPO>
OUT=~/gikh-release-<VERSION>
scripts/release/local-release.sh "$OUT"          # privacy scan runs here; any finding stops it
git -C "$OUT/gikh.git" log --oneline             # one commit, tagged <VERSION>
git -C "$OUT/gikh.git" ls-files | head -50       # look: only Package.*, Sources/, Plugins/, README.md, docs/install.md, LICENSE.md
git -C "$OUT/gikh.git" remote add origin "$GIKH_PACKAGE_URL"
git -C "$OUT/gikh.git" push origin HEAD:main --tags        # PUSH
```

## 3. Pin the formula to the host's tarball and push the tap — **PUSH**

The host's tag archive is not byte-identical to the local one, so the formula's hash is taken from
the download.

```sh
export GIKH_TARBALL_URL=https://github.com/<OWNER>/<REPO>/archive/refs/tags/<VERSION>.tar.gz
OUT2=~/gikh-release-<VERSION>-tap
scripts/release/local-release.sh "$OUT2"         # same tree; downloads the tarball, writes the formula with its sha256
cat "$OUT2/homebrew-gikh/Formula/gikh.rb"        # look: url, sha256, homepage, license
git -C "$OUT2/homebrew-gikh" remote add origin "$GIKH_TAP_URL"
git -C "$OUT2/homebrew-gikh" push origin HEAD:main         # PUSH
```

Check that `$OUT2/gikh.git` has the same tree as `$OUT/gikh.git`
(`git -C … rev-parse HEAD^{tree}` on both); only the first is pushed.

## 4. Prove the public install, on this machine

```sh
brew tap <OWNER>/gikh
brew install <OWNER>/gikh/gikh
gikh --version                                   # gikh <VERSION>
brew test gikh
```

Then one proof project against the public package URL: copy `evidence/WR/proof/xcode` to a scratch
directory, set its package URL to `$GIKH_PACKAGE_URL` `from: "<VERSION>"`, `xcodegen generate`,
`xcodebuild build -skipPackagePluginValidation`.

## 5. The release page (the user, on the host)

- A release for tag `<VERSION>` on `<OWNER>/<REPO>`; its notes are `docs/known-issues.md` with
  `<ISSUES-URL>` replaced by `https://github.com/<OWNER>/<REPO>/issues`.
- `docs/known-issues.md` is not in the release tree itself (the trimmed tree holds only
  `docs/install.md`; WR.7 pins that list).

## 6. Afterwards, in this repository

- Record the publication in `DECISIONS.md` and close task 0192.
- Leftovers that are the user's to delete: `~/gikh-acceptance-20261215-191922`,
  `~/gikh-acceptance-20261216-212338`, the `~/gikh-release-*` directories.

## If something is wrong after a push

A tag that has been fetched by anyone is not moved. Fix forward: bump `GikhCore.version`, release
`<VERSION+1>`, update the formula. An unpublished mistake (step 2 not yet pushed) is fixed by deleting
`$OUT` and starting again.
