# Task 0154: independent review of the second proposed lock change

Reviewer: independent (I wrote none of the change). Base: `qtpmqzmp` (HOLD). Inputs: `0154-report.md`
§7, `0154-review.md` (first review, REJECT), `0154-proposed-lock-change/` (README, `fixtures.patch`,
`mode-a-cli-Commands.swift.patch`, `W08.1-whole-run.log`), `scripts/checks/W08.1.sh`, `W09a.8.sh`,
`scripts/examples/check-2.sh`, `check-3.sh`, `check-8.sh`, `transcript_names.py`. Scratch: a copy of
`.mode-a` with the Commands.swift patch applied (`GIKH_MODE_A_DIR`), under the job's tmp directory,
deleted at the end. The real `.mode-a` was only read. Every build and check ran in the foreground,
one at a time, with a time limit.

## 1. The lock change is two hash lines, and both are right

- `git apply fixtures.patch`: `jj diff --stat Tests scripts` shows exactly
  `Tests/Fixtures/W08/apps/cli/sources.sha256` and `Tests/Fixtures/W08/apps/viewer/sources.sha256`,
  one line each. Nothing else under `Tests/` or `scripts/` changes. `anchors.txt` and the scan goldens
  are untouched.
- `shasum -a 256` of the patched copy: `cli/Sources/Commands.swift` = `63be8103…`, and
  `viewer/Harness/main.swift` = `3955a990…`. Both equal the new lines. The real `.mode-a` cli file
  is `22c2fec3…`, which is the old line.
- **The viewer change is comment-only, proven against the old hash.** I took
  `Examples/viewer/Harness/main.gikh` from before task 0150 (`rkwsnsup-`) and ran
  `gikh to-english … --module GikhViewer` with the viewer's project dictionary. It reported
  "0 ambiguous places". The output hashes to `8644d3e9…`, exactly the old pinned line.
  `diff` against today's `.mode-a/viewer/Harness/main.swift` shows only lines 1–5, all `//` comments
  (English header → Yiddish header). No code line differs.
- The cli edit is line 118 only (the patch: one `-`/`+` pair, line count unchanged).

## 2. Checks (`NO_COLOR=1 GIKH_MODE_A_DIR=<copy> scripts/check.sh --only <ID>`, fixtures patch applied)

| Check | Result |
|---|---|
| W08.1 (whole) | **PASS**. cli, swiftui, charts, swiftdata and viewer each report "scan table, yaml and diff equal the goldens; anchors and yaml-as-selection hold"; to-hybrid smoke holds. All 55 W08_1 tests pass. |
| W09a.2 (normal mode) | **PASS** |
| W09a.3 | **PASS** |
| W09a.8 | **PASS** |
| W09a.9 | **PASS** |
| W09a.12 | **PASS** |
| W09e.3 | **PASS** |

Every run also printed `FAIL LOCK`, `LOCK-PINNED` and `LOCK-AFTER`, as expected: the two fixture
files are changed but not in the manifest, and they are uncommitted (4 problems, all about those
two files). **These are not counted.** No other FAIL line appeared.

## 3. `Commands.gikh` is the tool's output, and it converts back

- I ran `gikh to-yiddish <copy>/cli/Sources --module TextTool` (the cli has no project dictionary),
  then `gikh fmt`. The tool reported "7 files, 0 names stay English; untranslated words: none".
  `cmp` against `qtpmqzmp`'s `Examples/cli/Sources/*.gikh` matches all 7 files, `Commands.gikh`
  included. The gikh was built from this tree with `swift build -Xswiftc -warnings-as-errors`.
- Line 118 of `Commands.gikh` holds no Latin letters except the `\n` escape inside the string.
- The diff of `Commands.gikh` in `qtpmqzmp` is that one line.
- The back direction is covered: W09a.3 passed, so to-english reproduces the edited original byte for
  byte and to-yiddish plus fmt gives the `.gikh` back.

## 4. `--help` of `פֿאַרוואַנדלען` / `convert`: three lines, same breaks; margin; failure if moved

From fresh transcripts (§5), lines 83–85 of each:

```
  <style>                 אין װעלכן סטיל צו שרײַבן די בוכשטאַבן פֿונעם טעקסט.
                          אַלע מעגלעכע סטילן: upper, lower, title, sentence
                          (values: upper, lower, title, sentence)
  <סטיל>                  אין װעלכן סטיל צו שרײַבן די בוכשטאַבן פֿונעם טעקסט.
                          אַלע מעגלעכע סטילן: אױבערשט, נידעריקער, טיטל, זאַץ
                          (values: אױבערשט, נידעריקער, טיטל, זאַץ)
```

**How I measured the margin.** I copied ArgumentParser's own `String.wrapped(to:wrappingIndent:)`
from the checkout this build used (`Utilities/StringExtensions.swift`) into a script. I fed it the
text that `HelpGenerator` composes: abstract + " " + `(values: …)`, width 80, indent 26. Its output
for the real list reproduces the three lines above exactly. Lengths are in Swift `Character`s, which
are grapheme clusters, so niqqud marks do not count. The prefix `אַלע מעגלעכע סטילן: ` is 19, and both
lists are 29.

**The margin.** The breaks stay the same while the Yiddish list is **26 to 34 characters**: up to
3 shorter or 5 longer than today.
- At 35 or more, the last value wraps onto a new line, which gives four lines.
- At 25 or fewer, `(values:` moves up onto line 2.

This matches the proposal README.

**A moved break makes W09a.8 fail. It has two gates:**
1. `check-8.sh` compares the fresh Yiddish transcript to the committed `expected-transcript.txt` with
   `cmp`. A moved break fails this unless someone also rewrites the expected file.
2. Even if they did, `transcript_names.py` compares the two transcripts line by line. I put the
   moved-break form into a copy of `expected-transcript.txt` (`(values:` at the end of line 2) and ran
   it with the check's arguments. It exits 1: "differs: block '$ טעקסט־געצײַג פֿאַרוואַנדלען --help',
   line 8 … not derived names". Against the unmodified file, the same run exits 0
   (123 names, 184 lines).

## 5. Expected transcripts equal fresh runs

- `scripts/examples/build.sh cli mode-b` and `build.sh cli mode-a` both exit 0 with 0 `warning:` lines.
  The mode-a build regenerates from the `.gikh`, which by W09a.3 is byte-identical to the edited
  original. W09a.2 built the original itself.
- I ran each transcript in a fresh scratch directory with a copy of `Samples/`:
  - `transcript.sh` against the Yiddish executable `cmp`-equals `Examples/cli/expected-transcript.txt`
    and `evidence/W09/cli/transcript.txt`.
  - `mode-a/run-transcript.sh` against `texttool` `cmp`-equals
    `Examples/cli/mode-a/expected-transcript.txt` and `evidence/W09/cli/mode-a-transcript.txt`.
  - Only the help block of §4 differs from the previous expected files.
- `Examples/cli/mode-a.sha256` passes `shasum -c` against the patched copy (7 of 7). Its
  `Commands.swift` line is `63be8103…`, the same as the new fixture line.

**Observation (not blocking):** the renewed `evidence/W09/cli/mode-a-build.log` has 205 lines; the
previous one had 901. The difference is that ArgumentParser was already built in the DerivedData:
66 package compile steps are gone. The app target's own steps are all there (15, the same as before),
and the log ends in `** BUILD SUCCEEDED **` with no warning. W09a.2 accepts it. If "a full xcodebuild
log" (check-2.sh header) is meant to include dependencies, regenerate it from a clean DerivedData
when landing. Nothing checks that.

## After the review

`jj restore Tests` was run. `jj diff --stat Tests scripts` is empty. Nothing is committed under
`Tests/`, `scripts/`, `Spikes/`, `Examples/` or `Sources/`. No command was refused, and no spurious
failure occurred.

## Verdict

The change is what it claims:
- Two hash lines, each reproduced. The viewer line is proven comment-only against the old pinned hash.
- W08.1 passes for all five apps with the anchors untouched.
- The listed W09 checks pass.
- The HOLD's `Commands.gikh` and both transcripts are exactly what the tools produce.
- A moved wrap would fail W09a.8 at two gates.

The margin (26–34 characters for the Yiddish value list) is narrow but stated, and it fails loudly.
When landing, follow the README's order: the `.mode-a` edit, then the fixtures plus relock with a
D-entry, then the HOLD change.

VERDICT: APPROVE
