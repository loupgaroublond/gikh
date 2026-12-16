# WR.7 lock change: independent review of the privacy-scan allowance

Reviewer: an independent agent that wrote none of the proposal. Under review:
`evidence/WR/wr7-proposed-lock-change/privacy-allowance.patch` (parent change `prtyxlmn`). One
round. Every fixture used the made-up git user "Zelda Quuxbert" through `GIT_CONFIG_GLOBAL`; the
real name, email and home path are written `<name>`, `<email>`, `<home>`. Scratch lived in the job's
temporary directory and is deleted.

## Summary

The allowance is as narrow as the README says: across 40 attack fixtures and a rule-by-rule diff,
the patched scan lets through nothing the old one refused except the two holder-line shapes in the
`LICENSE.md` directly under `--root`. Two findings, neither a block, both fixed by the diff at the end:

1. **WR.7 scan scope narrowed** (no block today, but the check could in principle pass wrongly).
   The patch changes the scanned PATH as well as the root, from `$WORK/unpacked` to
   `$WORK/unpacked/gikh-$VERSION`. A file at the tarball's top level, beside the prefix directory,
   was scanned before and is not after; the tag/tarball comparison lists only files inside the prefix,
   so nothing else would catch it. Today the tarball is `git archive --prefix=gikh-$VERSION/`, and all
   135 entries are under the prefix (checked), so the same 111 files are scanned. But changing only
   `--root` and keeping the path `$WORK/unpacked` gives the allowance with no loss: a file planted
   beside the prefix holding the name is refused as `../stray.txt:1` (checked). The formula and tap
   repository were not scanned by WR.7 before and are not now (unchanged); `local-release.sh` scans
   the release repository with itself as root (unchanged).
2. **Self-test mutation survivor.** The mutant "ignore `--root`" (allow the `LICENSE.md` directly
   under the scanned path) passes all 28 cases. Case 7 ("scanned without `--root`") is refused for
   the wrong reason: run from `mktemp -d`, the absolute file name matches "a per-user temporary path"
   (`/var/folders/..`), so the case passes on any scan. Fixed by running that case on a path relative
   to the temporary directory, and by three cases where the root and the scanned path differ.

## 1. Self-test and attacks

The patch applies cleanly; the three locked hashes it writes into `Tests/tests.lock` match the
patched files; `testlock.py verify --tree-only` passes; the self-test passes 28 of 28.

Attack fixtures, old scan vs patched scan (all `--root <dir> <dir>` unless noted):

| fixture | old | new |
|---|---|---|
| copyright line + the git email / another email / a home path | refused | refused (name AND email/path reported) |
| copyright line + trailing text; + trailing period; text before the name; second holder before the owner; owner "and" someone else; the name twice | refused | refused |
| `sub/LICENSE.md`, `LICENSE.md.bak`, `license.md`, `LICENSE.MD`, `LICENSE`, a directory named after the holder | refused | refused |
| symlink `LICENSE.md` -> `other.txt` | refused (target scanned under its own name; symlinks are skipped, unchanged) | refused |
| `--root` with `..`, with a trailing slash, as a relative path; `LICENSE.md` passed as a file with `--root` | refused | allowed (same root file: intended) |
| `--root <dir>/sub`, scanning `<dir>` whose own `LICENSE.md` names the holder | refused | refused (`../LICENSE.md`) |
| CRLF endings (copyright line, holder definition) | refused | allowed (intended: `\s*` takes the CR) |
| leading BOM; leading spaces; tab for a space | refused | refused (stricter than needed; harmless) |
| year range; lowercase name | refused | allowed (intended; the name is matched case-insensitively, as the deny list does) |
| middle initial; first name only; surname only | refused | refused (name-part rule unchanged) |
| allowed line + the name on another line | refused | refused at that other line only |
| allowed line + vertical tab / U+2028 / CR-only break + more text | refused | refused |
| NUL in the line; invalid UTF-8 before the name | refused | refused |
| holder definition without its number | refused | refused |
| Arabic-Indic digits as the year | refused | allowed (harmless: `\d` is Unicode; the line still holds only the name) |
| 10 MB `LICENSE.md`, name on its last line / clean | refused / refused | refused at line 600002 / allowed; no slowdown worth noting |
| no `--root` | refused | refused |

No output of the patched scan contains the fixture name or email, except the file-NAME case the
README already notes.

## 2. Every other rule unchanged

One scratch tree (README.md, root and nested `LICENSE.md`, `LICENSE`, `docs/x.txt`), each file holding
one line per rule: account name, home path, both host names, the git email, an unlisted and an
allow-listed email, the full name, a name part, a UUID, both per-user temporary path shapes,
both home-directory path shapes, an encoded home path, the two holder lines, and holder lines with the account
name, the home path, the host name or a UUID appended. Old and patched scan output, diffed:

- with `--root`: identical except that the two pure holder lines of the root `LICENSE.md` are no
  longer reported (145 -> 143 findings); holder lines carrying anything else still report the name;
- without `--root`: identical (161 lines each).

## 3. Mutations (self-test as proposed / with the diff below)

| mutant | proposed self-test | corrected self-test |
|---|---|---|
| name allowed on any line of `LICENSE.md` | killed (6 cases) | killed (6) |
| any file named `LICENSE.md` | killed (3) | killed (4) |
| email rule skipped in the license | killed (2) | killed (2) |
| `--root` ignored (the `LICENSE.md` directly under the scanned path) | **SURVIVES** | killed (3: cases 7, 24, 25) |
| `search` instead of `fullmatch` | killed (2) | killed (2) |

Corrected self-test: 31 of 31 on the patched scan; on the old scan 5 failures (the allowed cases, as
the README explains for its case 20, plus new case 25).

## 4. Release checks with the patch

Read first: WR.7 runs `local-release.sh` into a temporary directory (no `GIKH_TARBALL_URL`, so no
`curl`; it publishes, pushes and taps nothing, installs nothing) and inspects it; WR.5 renders
install.md and scans files; WR.6 reads committed evidence only. All local.

- proposed patch: `check.sh WR.7 WR.5 WR.6` -> PASS, PASS, PASS (WR.7: 111 files scanned).
- with the diff below: PASS, PASS, PASS (WR.7: 111 files scanned; WR.5 also scans the new self-test);
  `testlock.py verify --tree-only`: 1396 locked files verified.

Then `jj restore scripts Tests`; `jj diff --stat Tests scripts` is empty.

## 5. Privacy of the lane's evidence

The seven files committed in `30d2e1cb..prtyxlmn` and their descriptions: zero hits for the git
user's name, any part of it of 4+ letters, the email, the account name, or `/Users/`. The scan
itself over them: nothing found. This report: written with placeholders only, and scanned.

## Corrected diff (applies on top of `privacy-allowance.patch`)

```diff
--- a/Tests/tests.lock
+++ b/Tests/tests.lock
@@ -1330,10 +1330,10 @@
 d19808b6ea0e321c79a0240c5ea764829604669702a458c0689ced1f1413f13d  scripts/release/checks/WR.4.sh
 c140bb3cf6f9afedc7e6c82324f281de5174c1e4c640cf0de873bdcdf396b14b  scripts/release/checks/WR.5.sh
 521bf3f6e84baa7494afaa2839d4f159cf540e4f94ef4362242931b46580f2fa  scripts/release/checks/WR.6.sh
-4e980e1096ca61c661ecf42aa101a7795dc7ffb9943f44a43005935c557f55d1  scripts/release/checks/WR.7.sh
+13b33e9eca1bbcbe18aa2db83f26aa0f2a71fb3474bad105877c17002de523a9  scripts/release/checks/WR.7.sh
 6ec7a341f770079a4da64a018cbf98462f28fe3a9bbd9e442a790336de89efae  scripts/release/collect-acceptance.sh
 3077929b481747834208cb3d410905d2bf09092733ce558607edd84498919824  scripts/release/local-release.sh
-c845fb6654f40d46cecadc8b00ef7cc6648c54833f23c1da4f376936a95e2a03  scripts/release/privacy-scan-selftest.sh
+f54daf7f104d140d62a0a7ed2e1a0dc42cbb081fa1987b7c359326f3f066883c  scripts/release/privacy-scan-selftest.sh
 4896bf1f372a18820c14344ba7268a49bd458457c20e6ddd263400fe8d5e2352  scripts/release/privacy-scan.py
 3eddc27b28512c348ec1f5d570fd4ce526c36b31202f647f9a71611e57c755ef  scripts/release/proof-build.sh
 174991636228d8f8d42e206b16d9d9a32cd394f024e36f29a7709f6d3652520e  scripts/release/release-build-proof.sh
--- a/scripts/release/checks/WR.7.sh
+++ b/scripts/release/checks/WR.7.sh
@@ -54,5 +54,5 @@
 if not any(f.startswith("LICENSE") for f in tag):
     print("NOTE: the release has no LICENSE; choosing one is the user's decision (evidence/WR/fix-report.md)")
 PYTHON
-python3 -I "$ROOT/scripts/release/privacy-scan.py" --root "$WORK/unpacked/gikh-$VERSION" "$WORK/unpacked/gikh-$VERSION" || fail "the release tarball holds private data"
+python3 -I "$ROOT/scripts/release/privacy-scan.py" --root "$WORK/unpacked/gikh-$VERSION" "$WORK/unpacked" || fail "the release tarball holds private data"
 echo "the release is trimmed, its tarball is its tag, and it holds nothing private"
--- a/scripts/release/privacy-scan-selftest.sh
+++ b/scripts/release/privacy-scan-selftest.sh
@@ -19,11 +19,17 @@
 failures=0; n=0
 # tree <dir> <file> <line>...   (re)creates the file with the given lines
 tree() { local d="$T/$1" f="$2"; shift 2; mkdir -p "$d/$(dirname "$f")"; printf '%s\n' "$@" > "$d/$f"; }
-# expect <allowed|refused> <description> <dir> [--no-root]
+# expect <allowed|refused> <description> <dir> [--no-root | --sub <subdir> | --root-sub <subdir>]
+# --no-root scans the directory by a path relative to $T: an absolute temporary path would itself be refused.
+# --sub <subdir> scans <dir>/<subdir> with --root <dir>; --root-sub <subdir> scans <dir> with --root <dir>/<subdir>
+# (how WR.7 scans the unpacked tarball): the allowance follows --root, not the scanned path.
 expect() {
     local want="$1" what="$2" d="$T/$3" out rc
     n=$((n + 1))
-    if [ "${4:-}" = "--no-root" ]; then out="$(python3 -I "$SCAN" "$d" 2>&1)"; else out="$(python3 -I "$SCAN" --root "$d" "$d" 2>&1)"; fi
+    if [ "${4:-}" = "--no-root" ]; then out="$(cd "$T" && python3 -I "$SCAN" "$3" 2>&1)"
+    elif [ "${4:-}" = "--sub" ]; then out="$(python3 -I "$SCAN" --root "$d" "$d/$5" 2>&1)"
+    elif [ "${4:-}" = "--root-sub" ]; then out="$(python3 -I "$SCAN" --root "$d/$5" "$d" 2>&1)"
+    else out="$(python3 -I "$SCAN" --root "$d" "$d" 2>&1)"; fi
     rc=$?
     local ok=1
     if [ "$want" = allowed ]; then [ $rc -eq 0 ] || ok=0; else [ $rc -eq 1 ] || ok=0; fi
@@ -82,6 +88,12 @@
 expect refused "a second LICENSE.md in a subdirectory beside the root one" e2
 tree e3 gikh-1.0/LICENSE.md "$COPY"
 expect refused "LICENSE.md one directory below the scan root (a tarball prefix is not the root)" e3
+tree e4 gikh-1.0/LICENSE.md "$COPY"
+expect refused "LICENSE.md directly under the scanned path but not under --root" e4 --sub gikh-1.0
+tree e5 gikh-1.0/LICENSE.md "$COPY"
+expect allowed "--root names the tarball prefix and its parent is scanned: the prefix's LICENSE.md is the root one" e5 --root-sub gikh-1.0
+tree e6 gikh-1.0/LICENSE.md "$COPY"; tree e6 stray.txt "$COPY"
+expect refused "a file beside the --root directory is still scanned, without the allowance" e6 --root-sub gikh-1.0
 # f. no license: unchanged
 tree f1 README.md "Nothing here."; tree f1 Sources/a.swift "let x = 1"
 expect allowed "a tree without a license" f1
```

VERDICT: APPROVE WITH CHANGES
