# Review of task 0240: the product name in the acceptance collector and WR.6

Independent review of `evidence/WR/0240-proposed-lock-change/product-name.patch` (change `tmwtmswq`).
Reviewer: rev-0240 (claude-opus-5-5), 2026-12-16. Nothing built. Nothing run against Homebrew or tmux.

Read: task 0240, D-0192, `evidence/WR/0240-report.md`, the patch, the three scripts,
`docs/release-acceptance-spec.md` (line 16: "each GUI program produces a `.app`"),
`evidence/WR/acceptance/{rebuild,products}.tsv`, and the test-locking section of the handover.

## Does the patch apply?

`git apply --check -v` and `git apply` on `tmwtmswq` are clean for all three files. `bash -n` passes for
`collect-acceptance.sh` and `acceptance.sh`. Afterwards `jj restore scripts`, so the change holds no diff under `scripts/`.

## 1. `gui_product` in the collector

I extracted the function verbatim from the patched collector (awk over `^gui_product() {` .. `^}`) and ran it under
`set -euo pipefail` on directories I made in scratch:

| products directory holds | result |
|---|---|
| nothing | no-product |
| `x.app/` with no `Contents/MacOS` | no-product |
| `viewer.app` with an executable `Contents/MacOS/viewer` | `viewer.app` |
| two good `.app`s | no-product |
| one good `.app` and one whose `Contents/MacOS` file is not executable | the good one |
| one `.app` whose only file is not executable | no-product |
| one `.app` whose only "executable" is a directory | no-product |
| file mode 655 (group and other `x`, owner not) | no-product (BSD `find -perm -u+x` is honoured) |
| executable only in a subdirectory of `Contents/MacOS` | no-product (`-maxdepth 1`) |
| `.app` one level down (`sub/a.app`) | no-product |
| `My App.app` | `My App.app` |
| `גיך־קוקער.app` with executable `גיך־קוקער` | `גיך־קוקער.app` |
| `גיך קוקער $(touch PWNED).app` | that name, literally; nothing was executed |
| an `.app` literally named `*.app` | `*.app` (the literal name; glob not re-expanded) |
| a symlink `s.app` to a good `.app` | `s.app` (`[ -d ]` follows it) |
| `Contents/MacOS` a symlink to a directory with an executable | no-product (BSD `find` does not follow the start path) |
| `Contents/MacOS/e` a symlink to an executable | no-product (`-type f`) |
| a good `.app` and a regular file `b.app` | the good one |
| a hidden `.h.app` | no-product |
| a name with a newline | the name, newline included (see below) |
| a directory that does not exist | no-product |

The quoting is sound: every expansion is quoted, the glob is unquoted only where it must be, the name is
printed with `printf '%s'`, and the command substitution sits in an `elif` condition so `set -e` does not
fire. Zero or several qualifying bundles fail, as the task says.

Two corners, neither a wrong pass: a symlinked `.app` counts (Xcode does not produce one in
`Build/Products/Debug`, and the derived-data directory is fresh because the collected sources exclude
`DerivedData`); a name holding a tab or newline breaks the `rebuild.tsv` row, which WR.6 then reports as
"not in rebuild.tsv" (fails closed).

## 2. Can WR.6 pass where it should fail?

**No.** `products.tsv` is written by the collector (not by the session) from the session's working directory: the first
entry, sorted, in `<program>/DerivedData/Build/Products/Debug` that is an `.app` with a `Contents/MacOS`
directory, else `missing\t-`. In the patched WR.6 it only *narrows*. The product in `rebuild.tsv` comes from the
collector's own clean rebuild of the committed sources. It must already be `app:<non-empty>.app`, and it must
also equal `app:` plus the basename of the session's row. An absent, empty or malformed file or row gives `""`,
which never equals `app:` followed by anything; a `missing` row gives `-`. Neither can match a product that passes the
shape test. The cli branch is unchanged (`executable:cli` exactly). The result, plugin-output and sha256 checks
are unchanged and still run for every program.

Patched `WR.6.sh` was run with `GIKH_ROOT` set to a scratch root holding a copy of `evidence/WR/acceptance/`. On the
committed evidence unchanged it exits 1 with the two known viewer problems. Every case below first sets the viewer row to
`succeeded app:גיך־קוקער.app` (the implementer's proof shows the clean rebuild produces this); the case then applies its own mutation:

| case (mine unless marked) | exit | first message |
|---|---|---|
| base: viewer row corrected | 0 | passes |
| `products.tsv` deleted | 1 | recipes/charts/library/viewer: not the session's own product (none in products.tsv) |
| `products.tsv` empty (0 bytes) | 1 | same, all four GUI programs |
| `products.tsv` header only | 1 | same, all four GUI programs |
| viewer row removed from `products.tsv` | 1 | viewer: … (none in products.tsv) |
| viewer row in `products.tsv` with 3 columns | 1 | viewer: … (none in products.tsv) |
| rebuild `app:x.app`, products row `missing - 0` | 1 | viewer: product is app:x.app, not the session's own product - |
| rebuild `app:-`, products row `missing` | 1 | viewer: product is app:-, not app:<name>.app |
| cli rebuild row `app:cli.app` | 1 | cli: product is app:cli.app, not executable:cli |
| cli `app:cli.app` in both rebuild and products | 1 | cli: … not executable:cli |
| viewer rebuild `executable:viewer` | 1 | viewer: … not app:<name>.app |
| recipes rebuild says `app:charts.app` | 1 | recipes: … not the session's own product recipes.app |
| viewer products path ends in `Debug/` (basename empty) | 1 | viewer: … (none in products.tsv) |
| rebuild `app:גיך־קוקער` (no `.app`) in both files | 1 | viewer: … not app:<name>.app |
| rebuild `app:../גיך־קוקער.app` | 1 | viewer: … not the session's own product גיך־קוקער.app |
| viewer result `skipped` | 1 | viewer: the clean rebuild did not succeed (skipped) |
| viewer sha256 altered | 1 | viewer: … sha256 differs |
| a second viewer row `no-product` appended to `rebuild.tsv` | 1 | viewer: did not succeed (no-product) (last row wins) |
| rebuild name differs only by a combining-mark prefix | 1 | viewer: … not the session's own product גיך־קוקער.app |
| products path is the bare name `גיך־קוקער.app` (no directories) | 0 | passes: basename equal; not a wrong pass, the rebuild still made that app |
| implementer: products names `other.app` | 1 | (in the 0240 report, not re-run) |
| implementer: `no-product`, `app:.app`, result `failed` | 1 | (in the 0240 report, not re-run) |

For contrast, the unpatched `WR.6.sh` on the corrected row fails (`not app:viewer.app`), which is the defect.

Weakening, judged non-blocking under D-0164: the old rule also required the name to be the program's. A product is
still tied to the program by the scheme `-scheme $p` that the collector builds, by the sources' sha256, and by the plugin
outputs, so a wrongly named app is still an app built from those sources by that scheme. The spec asks only for a `.app`.

A false *failure* is possible, though not a false pass. If the session's `Debug` directory held a stale `.app` that sorts
before the real one, `products.tsv` names the stale one and WR.6 fails. That is acceptable, and the message shows both names.

## 3. Nothing else changes behaviour; are the comments true?

The diff of `acceptance.sh` is a header comment and text inside the `cat <<MSG` heredoc (no `$` or backtick added).
In the collector only the comment, the new function and the one `elif` change. In WR.6 only the product test and the
`built` table. **One comment is untrue:** "WR.6 reads the live Homebrew install". WR.6 reads only committed files (its own header, lines 3–5).
The *collector* reads the live install (step 2, `brew list/--prefix/--cellar/--repository`) into
`facts.json` → `homebrew_now`, and WR.6 checks those facts. The advice (collect, check WR.6, then clean up) is right. The reason
is that a failed WR.6 can be repaired only by collecting again, and the collector needs the install.
Also, `check.sh` (all checks) run before `--cleanup` would meet WR.4, which refuses while a `gikh` formula is installed. The text
says `check.sh WR.6`, so it is fine as written.

## Required changes (exact, to the patch)

Replace the two comment/usage lines that give the wrong reason:

```diff
-# Collect and run scripts/release/check.sh WR.6 BEFORE --cleanup: WR.6 reads the live Homebrew install.
+# Collect and run scripts/release/check.sh WR.6 BEFORE --cleanup: collecting reads the live Homebrew
+# install (facts.json), so a collection WR.6 rejects can be redone only while it is there.
```

```diff
-# and collect-acceptance.sh --cleanup removes it afterwards. Collect and run WR.6 BEFORE --cleanup:
-# WR.6 reads the live Homebrew install.
+# and collect-acceptance.sh --cleanup removes it afterwards. Collect and run WR.6 BEFORE --cleanup:
+# collecting reads the live Homebrew install, so a rejected collection can be redone only while it is there.
```

```diff
-  scripts/release/collect-acceptance.sh $RUN --cleanup  only AFTER WR.6 (it reads the live install): kill the tmux session, brew uninstall gikh, untap
+  scripts/release/collect-acceptance.sh $RUN --cleanup  only AFTER WR.6 passes (collecting needs the install): kill the tmux session, brew uninstall gikh, untap
```

The 0240 report's line "WR.6 reads the live Homebrew install" should be corrected in the same way. No logic change is required.

## Follow-ups (non-blocking)

- `products.tsv` (collector step 3) still takes the first `.app` with a `Contents/MacOS` *directory*, not the
  rule `gui_product` uses (exactly one, with an executable). Making them the same would remove the stale-bundle false failure.
  This needs a separate lock change, and only if it ever bites.
- The patched rule was proved on the collected evidence only. The collector end to end (privacy scan, replacement) is
  proved only by the next acceptance run.

VERDICT: APPROVE WITH CHANGES (comment wording only, the three diffs above; the logic is approved as is)
